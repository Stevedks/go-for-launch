import Foundation

struct SampleDataService: Sendable {
    let launches: [Launch]
    let portfolio: PortfolioSnapshot

    init(now: Date = .now) {
        let calendar = Calendar.current
        launches = [
            Launch(
                id: UUID(),
                name: "Aurora Pathfinder",
                mission: "Deploy a next-generation climate observation satellite to sun-synchronous orbit.",
                vehicle: "Falcon 9",
                payload: "Aurora climate observatory",
                provider: "SpaceX",
                site: "Vandenberg SFB, California",
                scheduledAt: calendar.date(byAdding: .day, value: 3, to: now) ?? now,
                status: .scheduled,
                isUpcoming: true,
                missionPatchURL: nil,
                officialStreamURL: URL(string: "https://www.youtube.com/@SpaceX"),
                timeline: Self.sampleTimeline
            ),
            Launch(
                id: UUID(),
                name: "Odyssey Relay",
                mission: "Deliver a communications payload to geostationary transfer orbit.",
                vehicle: "Falcon Heavy",
                payload: "Odyssey communications relay",
                provider: "SpaceX",
                site: "Kennedy Space Center, Florida",
                scheduledAt: calendar.date(byAdding: .day, value: 18, to: now) ?? now,
                status: .scheduled,
                isUpcoming: true,
                missionPatchURL: nil,
                officialStreamURL: nil,
                timeline: Self.sampleTimeline
            ),
            Launch(
                id: UUID(),
                name: "Polaris Research",
                mission: "A sample commercial microgravity research mission.",
                vehicle: "Falcon 9",
                payload: "Polaris microgravity laboratory",
                provider: "SpaceX",
                site: "Cape Canaveral SFS, Florida",
                scheduledAt: calendar.date(byAdding: .day, value: -12, to: now) ?? now,
                status: .successful,
                isUpcoming: false,
                missionPatchURL: nil,
                officialStreamURL: URL(string: "https://www.youtube.com/@SpaceX"),
                timeline: Self.sampleTimeline
            ),
            Launch(
                id: UUID(),
                name: "Horizon Mapper",
                mission: "A sample Earth-imaging constellation deployment.",
                vehicle: "Falcon 9",
                payload: "Six Horizon imaging satellites",
                provider: "SpaceX",
                site: "Vandenberg SFB, California",
                scheduledAt: calendar.date(byAdding: .day, value: -34, to: now) ?? now,
                status: .successful,
                isUpcoming: false,
                missionPatchURL: nil,
                officialStreamURL: nil,
                timeline: Self.sampleTimeline
            )
        ]

        let holdings = [
            Holding(id: UUID(), symbol: "SPCX", name: "SpaceX — Sample Data", shares: 14, value: 2_246.72, returnPercent: 6.1),
            Holding(id: UUID(), symbol: "LUNA", name: "Lunar Systems", shares: 22, value: 1_744.60, returnPercent: -1.7),
            Holding(id: UUID(), symbol: "NOVA", name: "Nova Propulsion", shares: 9, value: 1_126.35, returnPercent: 4.9)
        ]
        portfolio = PortfolioSnapshot(
            totalValue: 5_457.03,
            totalReturn: 347.18,
            totalReturnPercent: 6.79,
            holdings: holdings
        )
    }

    private static let sampleTimeline = [
        MissionEvent(id: UUID(), title: "Liftoff", detail: "Vehicle clears the launch tower.", timeFromLaunch: 0),
        MissionEvent(id: UUID(), title: "Max Q", detail: "Peak aerodynamic pressure.", timeFromLaunch: 72),
        MissionEvent(id: UUID(), title: "Stage separation", detail: "First and second stages separate.", timeFromLaunch: 154),
        MissionEvent(id: UUID(), title: "Payload deployment", detail: "Payload deploys into its target orbit.", timeFromLaunch: 3_210)
    ]
}

extension SampleDataService: LaunchService {
    func fetchLaunches() async throws -> LaunchFeed {
        LaunchFeed(launches: launches, source: .sample, updatedAt: .now)
    }
}
