import Foundation

protocol RedditAPIClient: Sendable {
    func fetchListing(_ request: RedditListingRequest) async throws -> RedditListing
}

enum RedditAPIClientError: LocalizedError, Equatable, Sendable {
    case notConfigured
    case authenticationRequired
    case rateLimited
    case offline
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            "Reddit access is not configured. Approved API access and a secure backend are required."
        case .authenticationRequired:
            "The Reddit backend could not authenticate with Reddit’s approved Data API."
        case .rateLimited:
            "Reddit’s API rate limit has been reached. Please try again later."
        case .offline:
            "Reddit community posts are unavailable while offline."
        case .invalidResponse:
            "The Reddit service returned an unexpected response."
        }
    }
}
