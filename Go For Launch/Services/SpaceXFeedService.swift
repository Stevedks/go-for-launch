import Foundation

protocol SpaceXFeedService: Sendable {
    func fetchFeed() async throws -> SpaceXFeed
}

enum SpaceXFeedServiceError: LocalizedError, Sendable {
    case unavailable
    case invalidResponse
    case rateLimited(retryAfter: Date?)

    var errorDescription: String? {
        switch self {
        case .unavailable:
            "SpaceX updates are unavailable right now."
        case .invalidResponse:
            "The updates service returned an unexpected response."
        case .rateLimited:
            "The X service rate limit has been reached."
        }
    }
}
