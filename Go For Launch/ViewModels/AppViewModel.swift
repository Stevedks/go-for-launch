import Foundation
import Observation

@Observable
final class AppViewModel {
    let launches: [Launch]
    let portfolio: PortfolioSnapshot

    init(dataService: SampleDataService) {
        launches = dataService.launches
        portfolio = dataService.portfolio
    }

    var upcomingLaunches: [Launch] {
        launches.filter(\.isUpcoming).sorted { $0.scheduledAt < $1.scheduledAt }
    }

    var pastLaunches: [Launch] {
        launches.filter { !$0.isUpcoming }.sorted { $0.scheduledAt > $1.scheduledAt }
    }

    var nextLaunch: Launch? {
        upcomingLaunches.first
    }
}
