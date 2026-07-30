import Foundation
import Observation
import OSLog

enum MarketLoadState: Equatable {
    case loading
    case loaded
    case delayed
    case offline(Date)
    case sample
    case empty
    case rateLimited
    case error(String)
}

@MainActor
@Observable
final class MarketViewModel {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "GoForLaunch",
        category: "MarketData"
    )

    private(set) var snapshot: MarketSnapshot?
    private(set) var state: MarketLoadState = .loading
    var selectedRange: MarketRange = .oneWeek

    private let service: any MarketDataService
    private var hasLoaded = false
    private var isRefreshing = false

    init(service: any MarketDataService) {
        self.service = service
    }

    var selectedPoints: [MarketChartPoint] {
        snapshot?.charts[selectedRange] ?? []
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

        if showLoading && snapshot == nil {
            state = .loading
        }

        do {
            let snapshot = try await service.fetchMarketSnapshot()
            self.snapshot = snapshot
            switch snapshot.source {
            case .live:
                state = snapshot.hasQuote ? .loaded : .empty
            case .delayed:
                state = snapshot.hasQuote ? .delayed : .empty
            case .endOfDay:
                state = snapshot.hasQuote ? .loaded : .empty
            case .cache:
                state = snapshot.hasQuote ? .offline(snapshot.updatedAt) : .empty
            case .sample:
                state = .sample
                Self.logger.warning(
                    "Market view received Sample Data. This is expected only when MockMarketDataService was selected."
                )
            }
        } catch let error as MarketDataServiceError {
            Self.logger.error(
                "Market request failed without switching to Sample Data: \(error.localizedDescription, privacy: .public)."
            )
            if error == .rateLimited {
                state = .rateLimited
            } else if snapshot == nil {
                state = .error(error.localizedDescription)
            }
        } catch {
            Self.logger.error(
                "Market request failed without switching to Sample Data: \(error.localizedDescription, privacy: .public)."
            )
            if snapshot == nil {
                state = .error(error.localizedDescription)
            }
        }
    }
}
