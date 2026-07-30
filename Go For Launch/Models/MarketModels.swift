import Foundation

enum MarketRange: String, CaseIterable, Codable, Identifiable, Sendable {
    case oneDay = "1D"
    case oneWeek = "1W"
    case oneMonth = "1M"
    case threeMonths = "3M"
    case yearToDate = "YTD"
    case all = "All"

    var id: Self { self }
}

enum MarketSessionStatus: String, Codable, Sendable {
    case preMarket = "Pre-Market"
    case open = "Market Open"
    case afterHours = "After Hours"
    case closed = "Market Closed"
    case endOfDay = "End-of-Day"

    var symbol: String {
        switch self {
        case .open: "circle.fill"
        case .preMarket, .afterHours: "clock.fill"
        case .closed: "moon.fill"
        case .endOfDay: "calendar.badge.checkmark"
        }
    }
}

enum MarketDataSource: String, Codable, Sendable {
    case live
    case delayed
    case endOfDay
    case cache
    case sample
}

struct MarketChartPoint: Identifiable, Codable, Sendable {
    let id: UUID
    let date: Date
    let price: Double
}

struct MarketSnapshot: Codable, Sendable {
    let companyName: String
    let legalName: String
    let ticker: String
    let exchange: String
    let currencyCode: String
    let currentPrice: Double?
    let previousClose: Double?
    let marketStatus: MarketSessionStatus
    let updatedAt: Date
    let source: MarketDataSource
    let charts: [MarketRange: [MarketChartPoint]]

    var dollarChange: Double? {
        guard let currentPrice, let previousClose else { return nil }
        return currentPrice - previousClose
    }

    var percentageChange: Double? {
        guard let dollarChange, let previousClose, previousClose != 0 else { return nil }
        return dollarChange / previousClose * 100
    }

    var hasQuote: Bool {
        currentPrice != nil && previousClose != nil
    }
}
