import SwiftUI

struct DashboardView: View {
    let marketViewModel: MarketViewModel
    let launchesViewModel: LaunchesViewModel
    let spaceXFeedViewModel: SpaceXFeedViewModel
    @State private var appeared = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppSpacing.lg) {
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    EyebrowText(text: "Go For Launch")
                    Text("Your spaceflight briefing")
                        .font(.largeTitle.weight(.bold))
                        .tracking(-0.8)
                }
                .padding(.top, AppSpacing.xs)

                MarketCard(viewModel: marketViewModel)
                    .premiumEntrance(appeared, delay: 0.05)

                if let launch = launchesViewModel.nextLaunch {
                    SectionHeading(title: "Next launch")
                    NavigationLink(value: launch.id) {
                        nextLaunchCard(launch)
                    }
                    .buttonStyle(PremiumPressButtonStyle())
                    .navigationDestination(for: UUID.self) { id in
                        if let launch = launchesViewModel.launches.first(where: { $0.id == id }) {
                            LaunchDetailView(launch: launch)
                        }
                    }
                } else if launchesViewModel.state == .loading {
                    SectionHeading(title: "Next launch")
                    LoadingCard()
                }

                SectionHeading(title: "SpaceX Updates", action: "On X")
                if let post = spaceXFeedViewModel.posts.first {
                    NavigationLink {
                        SpaceXFeedView(viewModel: spaceXFeedViewModel)
                    } label: {
                        SpaceXFeedPreview(post: post)
                    }
                    .buttonStyle(PremiumPressButtonStyle())
                    .premiumEntrance(appeared, delay: 0.22)
                } else if spaceXFeedViewModel.state == .loading {
                    LoadingCard()
                } else {
                    NavigationLink {
                        SpaceXFeedView(viewModel: spaceXFeedViewModel)
                    } label: {
                        SpaceXFeedStateCard(
                            symbol: "arrow.triangle.2.circlepath",
                            title: "Updates unavailable",
                            message: "Open the feed to retry."
                        )
                    }
                    .buttonStyle(PremiumPressButtonStyle())
                }
            }
            .padding(AppSpacing.screen)
        }
        .background(PremiumBackground())
        .scrollIndicators(.hidden)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            appeared = true
        }
    }

    private func nextLaunchCard(_ launch: Launch) -> some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        HStack(spacing: AppSpacing.sm) {
                            if launch.missionPatchURL != nil {
                                MissionPatchView(url: launch.missionPatchURL, size: 38)
                            }
                            launchIdentity(launch)
                        }
                        Spacer()
                        StatusBadge(status: launch.status)
                    }
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        if launch.missionPatchURL != nil {
                            MissionPatchView(url: launch.missionPatchURL, size: 48)
                        }
                        launchIdentity(launch)
                        StatusBadge(status: launch.status)
                    }
                }
                CountdownView(date: launch.scheduledAt)
                Label(launch.site, systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func launchIdentity(_ launch: Launch) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xxs) {
            Text(launch.name)
                .font(.title3.bold())
            Text(launch.vehicle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    let sample = SampleDataService()
    DashboardView(
        marketViewModel: MarketViewModel(service: MockMarketDataService()),
        launchesViewModel: LaunchesViewModel(service: sample),
        spaceXFeedViewModel: SpaceXFeedViewModel(service: MockSpaceXFeedService())
    )
}
