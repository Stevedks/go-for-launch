import SwiftUI

struct ContentView: View {
    private enum AppTab: Hashable {
        case dashboard, launches, updates, portfolio, more
    }

    @State private var viewModel: AppViewModel
    @State private var marketViewModel: MarketViewModel
    @State private var launchesViewModel: LaunchesViewModel
    @State private var spaceXFeedViewModel: SpaceXFeedViewModel
    @State private var redditFeedViewModel: RedditFeedViewModel
    @State private var selectedTab: AppTab = .dashboard
    @AppStorage(AppAppearance.storageKey)
    private var storedAppearance = AppAppearance.dark.rawValue

    init(
        dataService: SampleDataService = SampleDataService(),
        marketDataService: any MarketDataService = MockMarketDataService(),
        launchService: any LaunchService = LiveLaunchService(),
        spaceXFeedService: any SpaceXFeedService = MockSpaceXFeedService(),
        redditAPIClient: any RedditAPIClient = UnconfiguredRedditAPIClient()
    ) {
        _viewModel = State(initialValue: AppViewModel(dataService: dataService))
        _marketViewModel = State(initialValue: MarketViewModel(service: marketDataService))
        _launchesViewModel = State(initialValue: LaunchesViewModel(service: launchService))
        _spaceXFeedViewModel = State(
            initialValue: SpaceXFeedViewModel(service: spaceXFeedService)
        )
        _redditFeedViewModel = State(
            initialValue: RedditFeedViewModel(client: redditAPIClient)
        )
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Dashboard", systemImage: "square.grid.2x2.fill", value: .dashboard) {
                NavigationStack {
                    DashboardView(
                        marketViewModel: marketViewModel,
                        launchesViewModel: launchesViewModel,
                        spaceXFeedViewModel: spaceXFeedViewModel
                    )
                }
            }

            Tab("Launches", systemImage: "airplane.departure", value: .launches) {
                NavigationStack {
                    LaunchesView(viewModel: launchesViewModel)
                }
            }

            Tab("Updates", systemImage: "bell.and.waves.left.and.right.fill", value: .updates) {
                NavigationStack {
                    UpdatesView(
                        spaceXFeedViewModel: spaceXFeedViewModel,
                        redditFeedViewModel: redditFeedViewModel,
                        launchesViewModel: launchesViewModel
                    )
                }
            }

            Tab("Portfolio", systemImage: "chart.pie.fill", value: .portfolio) {
                NavigationStack {
                    PortfolioView(viewModel: viewModel)
                }
            }

            Tab("More", systemImage: "ellipsis.circle.fill", value: .more) {
                NavigationStack {
                    MoreView()
                }
            }
        }
        .tint(AppColors.accent)
        .preferredColorScheme(selectedAppearance.colorScheme)
        .sensoryFeedback(.selection, trigger: selectedTab)
        .task {
            async let market: Void = marketViewModel.loadIfNeeded()
            async let launches: Void = launchesViewModel.loadIfNeeded()
            async let updates: Void = spaceXFeedViewModel.loadIfNeeded()
            _ = await (market, launches, updates)

            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(900))
                    async let marketRefresh: Void = marketViewModel.refresh()
                    async let launchRefresh: Void = launchesViewModel.refresh()
                    async let feedRefresh: Void = spaceXFeedViewModel.refresh()
                    _ = await (marketRefresh, launchRefresh, feedRefresh)
                } catch {
                    break
                }
            }
        }
    }

    private var selectedAppearance: AppAppearance {
        AppAppearance(rawValue: storedAppearance) ?? .dark
    }
}

#if DEBUG
#Preview {
    ContentView(
        launchService: SampleDataService(),
        redditAPIClient: MockRedditAPIClient()
    )
}
#endif
