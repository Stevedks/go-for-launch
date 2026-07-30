import Foundation

/// Fetches normalized, licensed market data from an app-owned HTTPS backend.
/// Provider credentials and exchange entitlements must remain server-side.
struct BackendMarketDataService: MarketDataService {
    private let endpoint: URL
    private let session: URLSession
    private let cacheURL: URL

    init(endpoint: URL, session: URLSession = .shared, cacheURL: URL? = nil) {
        self.endpoint = endpoint
        self.session = session
        self.cacheURL = cacheURL ?? Self.defaultCacheURL
    }

    func fetchMarketSnapshot() async throws -> MarketSnapshot {
        do {
            var request = URLRequest(url: endpoint)
            request.timeoutInterval = 20
            request.cachePolicy = .reloadRevalidatingCacheData
            request.setValue("application/json", forHTTPHeaderField: "Accept")

            let (data, response) = try await session.data(for: request)
            guard let response = response as? HTTPURLResponse else {
                throw MarketDataServiceError.invalidResponse
            }
            if response.statusCode == 429 {
                throw MarketDataServiceError.rateLimited
            }
            guard (200..<300).contains(response.statusCode) else {
                throw MarketDataServiceError.invalidResponse
            }

            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let snapshot = try decoder.decode(MarketSnapshot.self, from: data)
            try? save(snapshot)
            return snapshot
        } catch let error as MarketDataServiceError {
            if error == .rateLimited {
                throw error
            }
            return try cachedSnapshot(or: error)
        } catch {
            return try cachedSnapshot(or: error)
        }
    }

    private func cachedSnapshot(or error: Error) throws -> MarketSnapshot {
        guard let cached = try? loadCache() else {
            throw error
        }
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

    private func save(_ snapshot: MarketSnapshot) throws {
        try FileManager.default.createDirectory(
            at: cacheURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(snapshot).write(to: cacheURL, options: .atomic)
    }

    private func loadCache() throws -> MarketSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(MarketSnapshot.self, from: Data(contentsOf: cacheURL))
    }

    private static var defaultCacheURL: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appending(path: "GoForLaunch/spcx-market.json")
    }
}
