import Foundation

struct MockSpaceXFeedService: SpaceXFeedService {
    func fetchFeed() async throws -> SpaceXFeed {
        try await Task.sleep(for: .milliseconds(550))

        let author = SpaceXPostAuthor(
            name: "SpaceX",
            username: "SpaceX",
            profileImageURL: nil
        )
        let posts = [
            SpaceXPost(
                id: "sample-interface-preview-1",
                text: "Sample post used to preview the SpaceX Updates interface. Live content will appear here when the secure X API backend is configured.",
                publishedAt: .now.addingTimeInterval(-2_700),
                author: author,
                media: [],
                engagement: nil,
                permalink: URL(string: "https://x.com/SpaceX")!,
                isSample: true
            ),
            SpaceXPost(
                id: "sample-offline-preview-2",
                text: "Sample Data: This offline-development item demonstrates typography, attribution, loading, and accessibility without representing a real SpaceX post.",
                publishedAt: .now.addingTimeInterval(-10_800),
                author: author,
                media: [],
                engagement: nil,
                permalink: URL(string: "https://x.com/SpaceX")!,
                isSample: true
            )
        ]

        return SpaceXFeed(posts: posts, updatedAt: .now, source: .sample)
    }
}
