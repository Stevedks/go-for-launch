import Foundation
import OSLog

/// Direct Massive client for local simulator development.
///
/// The API key is supplied at runtime through `MASSIVE_API_KEY`; it is never
/// stored in source or an app resource. Production App Store builds should use
/// `BackendMarketDataService` so a reusable provider credential is not exposed
/// inside the client process.
struct MassiveMarketDataService: MarketDataService {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "GoForLaunch",
        category: "MassiveMarketData"
    )

    private let apiKey: String
    private let session: URLSession
    private let cacheURL: URL
    private let now: @Sendable () -> Date

    init(
        apiKey: String,
        session: URLSession = .shared,
        cacheURL: URL? = nil,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.apiKey = apiKey
        self.session = session
        self.cacheURL = cacheURL ?? Self.defaultCacheURL
        self.now = now
    }

    func fetchMarketSnapshot() async throws -> MarketSnapshot {
        do {
            async let previousDay = fetchPreviousDayBar()
            async let history = fetchDailyHistory()
            let (latestBar, historicalBars) = try await (previousDay, history)
            let allBars = Self.merging(latestBar, into: historicalBars)
            guard let priorBar = allBars.last(where: { $0.timestamp < latestBar.timestamp }) else {
                throw MarketDataServiceError.noData
            }

            let snapshot = MarketSnapshot(
                companyName: "SpaceX",
                legalName: "Space Exploration Technologies Corp.",
                ticker: "SPCX",
                exchange: "Nasdaq",
                currencyCode: "USD",
                currentPrice: latestBar.close,
                previousClose: priorBar.close,
                marketStatus: .endOfDay,
                updatedAt: latestBar.date,
                source: .endOfDay,
                charts: [
                    .oneDay: [],
                    .oneWeek: Self.points(from: allBars, range: .oneWeek, latest: latestBar.date),
                    .oneMonth: Self.points(from: allBars, range: .oneMonth, latest: latestBar.date),
                    .threeMonths: Self.points(from: allBars, range: .threeMonths, latest: latestBar.date),
                    .yearToDate: Self.points(from: allBars, range: .yearToDate, latest: latestBar.date),
                    .all: Self.points(from: allBars, range: .all, latest: latestBar.date)
                ]
            )
            try? save(snapshot)
            Self.logger.notice(
                "Massive SPCX aggregate request succeeded. Source: end-of-day. Updated: \(snapshot.updatedAt.formatted(.iso8601), privacy: .public)."
            )
            return snapshot
        } catch let error as MarketDataServiceError {
            return try cachedSnapshot(or: error)
        } catch {
            return try cachedSnapshot(or: error)
        }
    }

    private func fetchPreviousDayBar() async throws -> AggregateResult {
        let response: AggregatesResponse = try await request(
            path: "/v2/aggs/ticker/SPCX/prev",
            queryItems: [URLQueryItem(name: "adjusted", value: "true")]
        )
        guard let bar = response.results?.last else {
            throw MarketDataServiceError.noData
        }
        return bar
    }

    private func fetchDailyHistory() async throws -> [AggregateResult] {
        let path = "/v2/aggs/ticker/SPCX/range/1/day/1970-01-01/\(Self.format(now()))"
        let response: AggregatesResponse = try await request(
            path: path,
            queryItems: [
                URLQueryItem(name: "adjusted", value: "true"),
                URLQueryItem(name: "sort", value: "asc"),
                URLQueryItem(name: "limit", value: "50000")
            ]
        )
        return response.results ?? []
    }

    private func request<Response: Decodable>(
        path: String,
        queryItems: [URLQueryItem] = []
    ) async throws -> Response {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.massive.com"
        components.path = path
        components.queryItems = queryItems
        guard let url = components.url else {
            throw MarketDataServiceError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else {
            Self.logger.error("Massive request failed without an HTTP response.")
            throw MarketDataServiceError.invalidResponse
        }
        let apiMessage = Self.apiErrorMessage(from: data) ?? "None supplied"
        Self.logger.notice(
            "Massive response for \(path, privacy: .public): HTTP \(response.statusCode, privacy: .public). API message: \(apiMessage, privacy: .public)."
        )
        switch response.statusCode {
        case 200..<300:
            break
        case 401, 403:
            throw MarketDataServiceError.authenticationFailed
        case 429:
            throw MarketDataServiceError.rateLimited
        default:
            throw MarketDataServiceError.invalidResponse
        }

        do {
            return try JSONDecoder().decode(Response.self, from: data)
        } catch {
            Self.logger.error(
                "Massive response decoding failed for \(path, privacy: .public): \(error.localizedDescription, privacy: .public)."
            )
            throw MarketDataServiceError.invalidResponse
        }
    }

    private func save(_ snapshot: MarketSnapshot) throws {
        try FileManager.default.createDirectory(
            at: cacheURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(snapshot).write(to: cacheURL, options: .atomic)
    }

    private func cachedSnapshot(or error: Error) throws -> MarketSnapshot {
        guard let cached = try? loadCache() else {
            Self.logger.error(
                "Massive request failed and no cache is available. Fallback reason: \(error.localizedDescription, privacy: .public)."
            )
            throw error
        }
        Self.logger.warning(
            "Using cached Massive data. Fallback reason: \(error.localizedDescription, privacy: .public). Cached update: \(cached.updatedAt.formatted(.iso8601), privacy: .public)."
        )
        return MarketSnapshot(
            companyName: cached.companyName,
            legalName: cached.legalName,
            ticker: cached.ticker,
            exchange: cached.exchange,
            currencyCode: cached.currencyCode,
            currentPrice: cached.currentPrice,
            previousClose: cached.previousClose,
            marketStatus: cached.marketStatus,
            updatedAt: cached.updatedAt,
            source: .cache,
            charts: cached.charts
        )
    }

    private func loadCache() throws -> MarketSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(MarketSnapshot.self, from: Data(contentsOf: cacheURL))
    }

    private static func merging(
        _ latest: AggregateResult,
        into history: [AggregateResult]
    ) -> [AggregateResult] {
        var byTimestamp = Dictionary(uniqueKeysWithValues: history.map { ($0.timestamp, $0) })
        byTimestamp[latest.timestamp] = latest
        return byTimestamp.values.sorted { $0.timestamp < $1.timestamp }
    }

    private static func points(
        from bars: [AggregateResult],
        range: MarketRange,
        latest: Date
    ) -> [MarketChartPoint] {
        let calendar = Calendar(identifier: .gregorian)
        let cutoff: Date?
        switch range {
        case .oneDay:
            return []
        case .oneWeek:
            cutoff = calendar.date(byAdding: .day, value: -7, to: latest)
        case .oneMonth:
            cutoff = calendar.date(byAdding: .month, value: -1, to: latest)
        case .threeMonths:
            cutoff = calendar.date(byAdding: .month, value: -3, to: latest)
        case .yearToDate:
            cutoff = calendar.date(from: calendar.dateComponents([.year], from: latest))
        case .all:
            cutoff = nil
        }

        return bars
            .filter { bar in
                bar.date <= latest && cutoff.map { bar.date >= $0 } ?? true
            }
            .map {
                MarketChartPoint(id: UUID(), date: $0.date, price: $0.close)
            }
    }

    private static func format(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    private static func apiErrorMessage(from data: Data) -> String? {
        guard let payload = try? JSONDecoder().decode(MassiveStatusResponse.self, from: data) else {
            return nil
        }
        return payload.error ?? payload.message ?? payload.status
    }

    private static var defaultCacheURL: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appending(path: "GoForLaunch/massive-spcx-eod-market.json")
    }
}

private struct MassiveStatusResponse: Decodable {
    let status: String?
    let error: String?
    let message: String?
}

private struct AggregatesResponse: Decodable {
    let results: [AggregateResult]?
}

private struct AggregateResult: Decodable {
    let close: Double
    let timestamp: Int64

    enum CodingKeys: String, CodingKey {
        case close = "c"
        case timestamp = "t"
    }

    var date: Date {
        Date(timeIntervalSince1970: TimeInterval(timestamp) / 1_000)
    }
}
