import Foundation

/// Production-safe default. It performs no request until Reddit has approved
/// the use case and an app-owned backend has explicitly been enabled.
struct UnconfiguredRedditAPIClient: RedditAPIClient {
    func fetchListing(_ request: RedditListingRequest) async throws -> RedditListing {
        throw RedditAPIClientError.notConfigured
    }
}
