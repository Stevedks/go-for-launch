import Foundation

struct MockMarketDataService: MarketDataService {
    private let now: Date

    init(now: Date = .now) {
        self.now = now
    }

    func fetchMarketSnapshot() async throws -> MarketSnapshot {
        try await Task.sleep(for: .milliseconds(450))

        return MarketSnapshot(
            companyName: "SpaceX",
            legalName: "Space Exploration Technologies Corp.",
            ticker: "SPCX",
            exchange: "Nasdaq",
            currencyCode: "USD",
            currentPrice: nil,
            previousClose: nil,
            marketStatus: .closed,
            updatedAt: now,
            source: .sample,
            charts: [
                .oneDay: [],
                .oneWeek: [],
                .oneMonth: [],
                .threeMonths: [],
                .yearToDate: [],
                .all: []
            ]
        )
    }
}
