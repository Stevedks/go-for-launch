import Foundation

enum RedditSort: String, CaseIterable, Codable, Identifiable, Sendable {
    case hot
    case new
    case top

    var id: Self { self }
    var title: String { rawValue.capitalized }
}

enum RedditTopPeriod: String, CaseIterable, Codable, Identifiable, Sendable {
    case today = "day"
    case week
    case month
    case all = "all"

    var id: Self { self }

    var title: String {
        switch self {
        case .today: "Today"
        case .week: "Week"
        case .month: "Month"
        case .all: "All Time"
        }
    }
}

enum RedditMediaKind: String, Codable, Sendable {
    case image
    case gallery
    case video
}

enum RedditListingSource: String, Codable, Sendable {
    case live
    case cache
    case preview
}

struct RedditListingRequest: Equatable, Sendable {
    let sort: RedditSort
    let topPeriod: RedditTopPeriod?
    let after: String?
    let limit: Int

    init(
        sort: RedditSort,
        topPeriod: RedditTopPeriod? = nil,
        after: String? = nil,
        limit: Int = 20
    ) {
        self.sort = sort
        self.topPeriod = sort == .top ? (topPeriod ?? .today) : nil
        self.after = after
        self.limit = min(max(limit, 1), 50)
    }
}

struct RedditListing: Codable, Sendable {
    let posts: [RedditPost]
    let after: String?
    let sort: RedditSort
    let topPeriod: RedditTopPeriod?
    let updatedAt: Date
    let source: RedditListingSource
}

struct RedditPost: Identifiable, Codable, Sendable {
    let id: String
    let title: String
    let subreddit: String
    let author: String
    let score: Int
    let commentCount: Int
    let createdAt: Date
    let flairText: String?
    let thumbnailURL: URL?
    let previewURL: URL?
    let mediaKind: RedditMediaKind?
    let isSpoiler: Bool
    let isNSFW: Bool
    let isRemoved: Bool
    let permalink: URL
    let reportURL: URL?
}
