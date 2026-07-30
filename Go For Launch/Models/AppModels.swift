import Foundation

enum MissionStatus: String, Codable, Sendable {
    case scheduled = "Scheduled"
    case successful = "Successful"
    case delayed = "Delayed"

    var symbol: String {
        switch self {
        case .scheduled: "clock.fill"
        case .successful: "checkmark.circle.fill"
        case .delayed: "exclamationmark.triangle.fill"
        }
    }
}

enum LaunchDataSource: String, Codable, Sendable {
    case live
    case cache
    case sample
}

struct Launch: Identifiable, Codable, Sendable {
    let id: UUID
    let name: String
    let mission: String
    let vehicle: String
    let payload: String
    let provider: String
    let site: String
    let scheduledAt: Date
    let status: MissionStatus
    let isUpcoming: Bool
    let missionPatchURL: URL?
    let officialStreamURL: URL?
    let timeline: [MissionEvent]
    var rocketFamily: String? = nil
    var payloadName: String? = nil
    var payloadType: String? = nil
    var familyLaunchNumber: Int? = nil
    var boosterSerial: String? = nil
    var boosterFlightNumber: Int? = nil
    var dataSource: LaunchDataSource = .sample

    var historicalContext: String? {
        guard let rocketFamily else { return nil }
        if rocketFamily.localizedCaseInsensitiveContains("Starship"),
           name.range(of: #"^Flight\s+\d+"#, options: [.regularExpression, .caseInsensitive]) != nil {
            return "\(rocketFamily) \(name)"
        }
        guard let familyLaunchNumber else { return nil }
        return "\(rocketFamily) Launch #\(familyLaunchNumber)"
    }
}

struct MissionEvent: Identifiable, Codable, Sendable {
    let id: UUID
    let title: String
    let detail: String
    let timeFromLaunch: TimeInterval
}

struct LaunchFeed: Codable, Sendable {
    let launches: [Launch]
    let source: LaunchDataSource
    let updatedAt: Date
}

struct Holding: Identifiable, Sendable {
    let id: UUID
    let symbol: String
    let name: String
    let shares: Double
    let value: Double
    let returnPercent: Double
}

struct PortfolioSnapshot: Sendable {
    let totalValue: Double
    let totalReturn: Double
    let totalReturnPercent: Double
    let holdings: [Holding]
}
