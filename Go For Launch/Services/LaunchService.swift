import Foundation

protocol LaunchService: Sendable {
    func fetchLaunches() async throws -> LaunchFeed
}

enum LaunchServiceError: LocalizedError {
    case invalidResponse
    case unavailable

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            "The launch service returned an unexpected response."
        case .unavailable:
            "Launch data is currently unavailable."
        }
    }
}
