import Foundation

/// Calls an app-owned HTTPS backend. The backend—not the iOS application—must
/// hold Reddit OAuth credentials and call only Reddit's officially authorized
/// OAuth Data API. The expected normalized response is:
/// `{ "posts": [RedditPost], "after": String?, "updatedAt": ISO8601Date }`.
struct BackendRedditAPIClient: RedditAPIClient {
    private let endpoint: URL
    private let session: URLSession
    private let cacheDirectory: URL

    init(endpoint: URL, session: URLSession = .shared, cacheDirectory: URL? = nil) {
        self.endpoint = endpoint
        self.session = session
        self.cacheDirectory = cacheDirectory ?? Self.defaultCacheDirectory
    }

    func fetchListing(_ listingRequest: RedditListingRequest) async throws -> RedditListing {
        do {
            var components = URLComponents(url: endpoint, resolvingAgainstBaseURL: false)
            var queryItems = [
                URLQueryItem(name: "subreddit", value: "SpaceXMasterrace"),
                URLQueryItem(name: "sort", value: listingRequest.sort.rawValue),
                URLQueryItem(name: "limit", value: String(listingRequest.limit))
            ]
            if let after = listingRequest.after {
                queryItems.append(URLQueryItem(name: "after", value: after))
            }
            if let topPeriod = listingRequest.topPeriod {
                queryItems.append(URLQueryItem(name: "t", value: topPeriod.rawValue))
            }
            components?.queryItems = queryItems

            guard let url = components?.url, url.scheme == "https" else {
                throw RedditAPIClientError.invalidResponse
            }

            var request = URLRequest(url: url)
            request.timeoutInterval = 20
            request.cachePolicy = .reloadRevalidatingCacheData
            request.setValue("application/json", forHTTPHeaderField: "Accept")

            let (data, response) = try await session.data(for: request)
            guard let response = response as? HTTPURLResponse else {
                throw RedditAPIClientError.invalidResponse
            }
            switch response.statusCode {
            case 200..<300:
                break
            case 401, 403:
                throw RedditAPIClientError.authenticationRequired
            case 429:
                throw RedditAPIClientError.rateLimited
            default:
                throw RedditAPIClientError.invalidResponse
            }

            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let payload = try decoder.decode(BackendRedditListingResponse.self, from: data)
            let listing = RedditListing(
                posts: payload.posts,
                after: payload.after,
                sort: listingRequest.sort,
                topPeriod: listingRequest.topPeriod,
                updatedAt: payload.updatedAt,
                source: .live
            )
            if listingRequest.after == nil {
                try? save(listing)
            }
            return listing
        } catch let error as RedditAPIClientError {
            if error == .authenticationRequired || error == .rateLimited || listingRequest.after != nil {
                throw error
            }
            return try cachedListing(for: listingRequest, or: error)
        } catch let error as URLError {
            guard listingRequest.after == nil else {
                throw RedditAPIClientError.offline
            }
            return try cachedListing(for: listingRequest, or: error)
        } catch {
            guard listingRequest.after == nil else { throw error }
            return try cachedListing(for: listingRequest, or: error)
        }
    }

    private func cachedListing(
        for request: RedditListingRequest,
        or error: Error
    ) throws -> RedditListing {
        guard let cached = try? loadCache(for: request) else {
            if error is URLError {
                throw RedditAPIClientError.offline
            }
            throw error
        }
        return RedditListing(
            posts: cached.posts,
            after: cached.after,
            sort: cached.sort,
            topPeriod: cached.topPeriod,
            updatedAt: cached.updatedAt,
            source: .cache
        )
    }

    private func save(_ listing: RedditListing) throws {
        try FileManager.default.createDirectory(
            at: cacheDirectory,
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(listing).write(to: cacheURL(for: listing.sort, period: listing.topPeriod), options: .atomic)
    }

    private func loadCache(for request: RedditListingRequest) throws -> RedditListing {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(
            RedditListing.self,
            from: Data(contentsOf: cacheURL(for: request.sort, period: request.topPeriod))
        )
    }

    private func cacheURL(for sort: RedditSort, period: RedditTopPeriod?) -> URL {
        let periodComponent = period?.rawValue ?? "none"
        return cacheDirectory.appending(path: "spacexmasterrace-\(sort.rawValue)-\(periodComponent).json")
    }

    private static var defaultCacheDirectory: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appending(path: "GoForLaunch/reddit")
    }
}

private struct BackendRedditListingResponse: Decodable {
    let posts: [RedditPost]
    let after: String?
    let updatedAt: Date
}
