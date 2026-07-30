import Foundation
import Observation

enum RedditFeedLoadState: Equatable {
    case loading
    case loaded
    case preview
    case notConfigured
    case authenticationRequired
    case offline(Date?)
    case empty
    case rateLimited
    case error(String)
}

@MainActor
@Observable
final class RedditFeedViewModel {
    private(set) var posts: [RedditPost] = []
    private(set) var state: RedditFeedLoadState = .loading
    private(set) var isLoadingMore = false
    var sort: RedditSort = .hot
    var topPeriod: RedditTopPeriod = .today

    private let client: any RedditAPIClient
    private let defaults: UserDefaults
    private var after: String?
    private var hasLoaded = false
    private var isRefreshing = false
    private var hiddenPostIDs: Set<String>

    private static let hiddenPostIDsKey = "reddit.hiddenPostIDs"

    init(client: any RedditAPIClient, defaults: UserDefaults = .standard) {
        self.client = client
        self.defaults = defaults
        hiddenPostIDs = Set(defaults.stringArray(forKey: Self.hiddenPostIDsKey) ?? [])
    }

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        hasLoaded = true
        await refresh(showLoading: true)
    }

    func select(_ newSort: RedditSort) async {
        guard sort != newSort else { return }
        sort = newSort
        resetForSelection()
        await refresh(showLoading: true)
    }

    func selectTopPeriod(_ period: RedditTopPeriod) async {
        guard topPeriod != period else { return }
        topPeriod = period
        guard sort == .top else { return }
        resetForSelection()
        await refresh(showLoading: true)
    }

    func refresh(showLoading: Bool = false) async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        if showLoading || posts.isEmpty {
            state = .loading
        }

        do {
            let listing = try await client.fetchListing(currentRequest(after: nil))
            after = listing.after
            posts = visiblePosts(listing.posts)
            apply(listing: listing)
        } catch let error as RedditAPIClientError {
            apply(error: error)
        } catch {
            state = posts.isEmpty ? .error(error.localizedDescription) : state
        }
    }

    func loadMoreIfNeeded(currentPost: RedditPost) async {
        guard currentPost.id == posts.last?.id,
              let after,
              !isLoadingMore,
              state == .loaded else {
            return
        }

        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            let listing = try await client.fetchListing(currentRequest(after: after))
            self.after = listing.after
            let existingIDs = Set(posts.map(\.id))
            posts.append(
                contentsOf: visiblePosts(listing.posts).filter { !existingIDs.contains($0.id) }
            )
        } catch let error as RedditAPIClientError where error == .rateLimited {
            state = .rateLimited
        } catch {
            // Keep already loaded real posts visible when pagination fails.
        }
    }

    func hide(_ post: RedditPost) {
        hiddenPostIDs.insert(post.id)
        defaults.set(Array(hiddenPostIDs).sorted(), forKey: Self.hiddenPostIDsKey)
        posts.removeAll { $0.id == post.id }
        if posts.isEmpty, state == .loaded {
            state = .empty
        }
    }

    private func resetForSelection() {
        posts = []
        after = nil
        hasLoaded = true
    }

    private func currentRequest(after: String?) -> RedditListingRequest {
        RedditListingRequest(
            sort: sort,
            topPeriod: sort == .top ? topPeriod : nil,
            after: after
        )
    }

    private func visiblePosts(_ candidates: [RedditPost]) -> [RedditPost] {
        candidates.filter {
            !$0.isNSFW && !$0.isRemoved && !hiddenPostIDs.contains($0.id)
        }
    }

    private func apply(listing: RedditListing) {
        switch listing.source {
        case .live:
            state = posts.isEmpty ? .empty : .loaded
        case .cache:
            state = posts.isEmpty ? .empty : .offline(listing.updatedAt)
        case .preview:
            state = posts.isEmpty ? .empty : .preview
        }
    }

    private func apply(error: RedditAPIClientError) {
        switch error {
        case .notConfigured:
            state = .notConfigured
        case .authenticationRequired:
            state = .authenticationRequired
        case .rateLimited:
            state = .rateLimited
        case .offline:
            state = .offline(nil)
        case .invalidResponse:
            state = .error(error.localizedDescription)
        }
    }
}
