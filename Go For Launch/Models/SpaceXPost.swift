import Foundation

struct SpaceXFeed: Codable, Sendable {
    let posts: [SpaceXPost]
    let updatedAt: Date
    let source: SpaceXFeedSource
}

enum SpaceXFeedSource: String, Codable, Sendable {
    case live
    case cache
    case sample
}

struct SpaceXPost: Identifiable, Codable, Sendable {
    let id: String
    let text: String
    let publishedAt: Date
    let author: SpaceXPostAuthor
    let media: [SpaceXPostMedia]
    let engagement: SpaceXPostEngagement?
    let permalink: URL
    let isSample: Bool
}

struct SpaceXPostAuthor: Codable, Sendable {
    let name: String
    let username: String
    let profileImageURL: URL?
}

struct SpaceXPostMedia: Identifiable, Codable, Sendable {
    enum Kind: String, Codable, Sendable {
        case image
        case video
        case animatedGIF
    }

    let id: String
    let kind: Kind
    let previewURL: URL
    let altText: String?
}

struct SpaceXPostEngagement: Codable, Sendable {
    let replies: Int?
    let reposts: Int?
    let likes: Int?
    let views: Int?
}
