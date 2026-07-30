import Foundation
import Observation

enum SpaceXFeedLoadState: Equatable {
    case loading
    case loaded
    case sample
    case offline(Date)
    case empty
    case rateLimited(Date?)
    case error(String)
}

@MainActor
@Observable
final class SpaceXFeedViewModel {
    private(set) var posts: [SpaceXPost] = []
    private(set) var state: SpaceXFeedLoadState = .loading
    private let service: any SpaceXFeedService
    private var hasLoaded = false
    private var isRefreshing = false

    init(service: any SpaceXFeedService) {
        self.service = service
    }

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        hasLoaded = true
        await refresh(showLoading: true)
    }

    func refresh(showLoading: Bool = false) async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        if showLoading && posts.isEmpty {
            state = .loading
        }

        do {
            let feed = try await service.fetchFeed()
            posts = feed.posts
            guard !posts.isEmpty else {
                state = .empty
                return
            }
            switch feed.source {
            case .live:
                state = .loaded
            case .cache:
                state = .offline(feed.updatedAt)
            case .sample:
                state = .sample
            }
        } catch let error as SpaceXFeedServiceError {
            if case .rateLimited(let retryAfter) = error {
                state = .rateLimited(retryAfter)
            } else if posts.isEmpty {
                state = .error(error.localizedDescription)
            }
        } catch {
            if posts.isEmpty {
                state = .error(error.localizedDescription)
            }
        }
    }
}
