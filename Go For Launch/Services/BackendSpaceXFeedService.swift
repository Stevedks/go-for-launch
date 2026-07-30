import Foundation

/// Reads a normalized SpaceX feed from an app-owned backend.
///
/// The backend, not the iOS app, is responsible for storing the X Bearer Token
/// and calling X API v2. This prevents reusable API credentials from shipping
/// inside the application bundle.
struct BackendSpaceXFeedService: SpaceXFeedService {
    private let endpoint: URL
    private let session: URLSession
    private let cacheURL: URL

    init(endpoint: URL, session: URLSession = .shared, cacheURL: URL? = nil) {
        self.endpoint = endpoint
        self.session = session
        self.cacheURL = cacheURL ?? Self.defaultCacheURL
    }

    func fetchFeed() async throws -> SpaceXFeed {
        do {
            var request = URLRequest(url: endpoint)
            request.timeoutInterval = 20
            request.cachePolicy = .reloadRevalidatingCacheData
            request.setValue("application/json", forHTTPHeaderField: "Accept")

            let (data, response) = try await session.data(for: request)
            guard let response = response as? HTTPURLResponse else {
                throw SpaceXFeedServiceError.invalidResponse
            }

            if response.statusCode == 429 {
                throw SpaceXFeedServiceError.rateLimited(
                    retryAfter: Self.retryDate(from: response)
                )
            }
            guard (200..<300).contains(response.statusCode) else {
                throw SpaceXFeedServiceError.invalidResponse
            }

            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let responseFeed = try decoder.decode(BackendFeedResponse.self, from: data)
            let feed = responseFeed.feed(source: .live)
            try? save(feed)
            return feed
        } catch let error as SpaceXFeedServiceError {
            if case .rateLimited = error {
                throw error
            }
            return try cachedFeed(or: error)
        } catch {
            return try cachedFeed(or: error)
        }
    }

    private func cachedFeed(or error: Error) throws -> SpaceXFeed {
        guard let cached = try? loadCache() else {
            throw error
        }
        return SpaceXFeed(posts: cached.posts, updatedAt: cached.updatedAt, source: .cache)
    }

    private func save(_ feed: SpaceXFeed) throws {
        try FileManager.default.createDirectory(
            at: cacheURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(feed).write(to: cacheURL, options: .atomic)
    }

    private func loadCache() throws -> SpaceXFeed {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(SpaceXFeed.self, from: Data(contentsOf: cacheURL))
    }

    private static func retryDate(from response: HTTPURLResponse) -> Date? {
        guard let value = response.value(forHTTPHeaderField: "Retry-After"),
              let seconds = TimeInterval(value) else {
            return nil
        }
        return .now.addingTimeInterval(seconds)
    }

    private static var defaultCacheURL: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appending(path: "GoForLaunch/spacex-feed.json")
    }
}

/// Contract returned by the secure backend after it maps the official X API
/// response. Text, timestamps, media and metrics must be passed through without
/// invention or editorial changes.
private struct BackendFeedResponse: Decodable {
    let posts: [SpaceXPost]
    let updatedAt: Date

    func feed(source: SpaceXFeedSource) -> SpaceXFeed {
        SpaceXFeed(posts: posts, updatedAt: updatedAt, source: source)
    }
}
