import Foundation

protocol MarketDataService: Sendable {
    func fetchMarketSnapshot() async throws -> MarketSnapshot
}

enum MarketDataServiceError: LocalizedError, Equatable, Sendable {
    case unavailable
    case invalidResponse
    case rateLimited
    case authenticationFailed
    case noData

    var errorDescription: String? {
        switch self {
        case .unavailable:
            "SPCX market data is unavailable right now."
        case .invalidResponse:
            "The market data service returned an unexpected response."
        case .rateLimited:
            "The market data service rate limit has been reached."
        case .authenticationFailed:
            "Massive rejected the API key or this endpoint is not included in the current plan."
        case .noData:
            "Massive did not return SPCX quote data."
        }
    }
}
