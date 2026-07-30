import Foundation
import Observation

enum LaunchesLoadState: Equatable {
    case loading
    case loaded
    case offlineCache(Date)
    case sampleFallback
    case empty
    case error(String)
}

@Observable
final class LaunchesViewModel {
    private(set) var launches: [Launch] = []
    private(set) var state: LaunchesLoadState = .loading
    private let service: any LaunchService
    private var hasLoaded = false
    private var isRefreshing = false

    init(service: any LaunchService) {
        self.service = service
    }

    var upcomingLaunches: [Launch] {
        launches.filter(\.isUpcoming).sorted { $0.scheduledAt < $1.scheduledAt }
    }

    var previousLaunches: [Launch] {
        launches.filter { !$0.isUpcoming }.sorted { $0.scheduledAt > $1.scheduledAt }
    }

    var nextLaunch: Launch? {
        upcomingLaunches.first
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

        if showLoading {
            state = .loading
        }

        do {
            let feed = try await service.fetchLaunches()
            launches = feed.launches
            if launches.isEmpty {
                state = .empty
            } else {
                switch feed.source {
                case .live:
                    state = .loaded
                case .cache:
                    state = .offlineCache(feed.updatedAt)
                case .sample:
                    state = .sampleFallback
                }
            }
        } catch {
            if launches.isEmpty {
                state = .error(error.localizedDescription)
            }
        }
    }
}
