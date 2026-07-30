#if DEBUG
import Foundation

/// Preview/test-only client. It is never selected as a production fallback.
struct MockRedditAPIClient: RedditAPIClient {
    func fetchListing(_ request: RedditListingRequest) async throws -> RedditListing {
        try await Task.sleep(for: .milliseconds(250))
        return RedditListing(
            posts: Self.previewPosts,
            after: nil,
            sort: request.sort,
            topPeriod: request.topPeriod,
            updatedAt: .now,
            source: .preview
        )
    }

    private static let previewPosts = [
        RedditPost(
            id: "preview-1",
            title: "Preview layout — no Reddit content",
            subreddit: "SpaceXMasterrace",
            author: "preview",
            score: 0,
            commentCount: 0,
            createdAt: .now,
            flairText: "PREVIEW DATA",
            thumbnailURL: nil,
            previewURL: nil,
            mediaKind: .image,
            isSpoiler: false,
            isNSFW: false,
            isRemoved: false,
            permalink: URL(string: "https://www.reddit.com/r/SpaceXMasterrace/")!,
            reportURL: nil
        )
    ]
}
#endif
