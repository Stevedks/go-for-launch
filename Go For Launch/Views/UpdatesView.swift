import SwiftUI

struct UpdatesView: View {
    let spaceXFeedViewModel: SpaceXFeedViewModel
    let redditFeedViewModel: RedditFeedViewModel
    let launchesViewModel: LaunchesViewModel
    @State private var appeared = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppSpacing.lg) {
                SectionHeading(title: "Official SpaceX")
                NavigationLink {
                    SpaceXFeedView(viewModel: spaceXFeedViewModel)
                } label: {
                    OfficialSpaceXUpdatesCard(viewModel: spaceXFeedViewModel)
                }
                .buttonStyle(PremiumPressButtonStyle())
                .premiumEntrance(appeared, delay: 0.02)

                communitySection
                    .premiumEntrance(appeared, delay: 0.08)

                missionSection
                    .premiumEntrance(appeared, delay: 0.14)
            }
            .padding(AppSpacing.screen)
        }
        .background(PremiumBackground())
        .scrollIndicators(.hidden)
        .navigationTitle("Updates")
        .refreshable {
            async let xRefresh: Void = spaceXFeedViewModel.refresh()
            async let redditRefresh: Void = redditFeedViewModel.refresh()
            async let launchRefresh: Void = launchesViewModel.refresh()
            _ = await (xRefresh, redditRefresh, launchRefresh)
        }
        .task {
            await redditFeedViewModel.loadIfNeeded()
        }
        .onAppear {
            appeared = true
        }
    }

    private var communitySection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            SectionHeading(title: "Community")

            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text("r/SpaceXMasterrace")
                    .font(.title2.weight(.bold))
                    .tracking(-0.35)
                Text("Read-only Reddit community posts")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Picker("Reddit post order", selection: sortBinding) {
                ForEach(RedditSort.allCases) { sort in
                    Text(sort.title).tag(sort)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityHint("Choose Hot, New, or Top posts")

            if redditFeedViewModel.sort == .top {
                Picker("Top post period", selection: topPeriodBinding) {
                    ForEach(RedditTopPeriod.allCases) { period in
                        Text(period.title).tag(period)
                    }
                }
                .pickerStyle(.segmented)
                .transition(.move(edge: .top).combined(with: .opacity))
                .accessibilityHint("Choose the time period for Top posts")
            }

            RedditFeedStateCard(
                state: redditFeedViewModel.state,
                retry: { Task { await redditFeedViewModel.refresh(showLoading: true) } }
            )

            ForEach(redditFeedViewModel.posts) { post in
                RedditPostCard(
                    post: post,
                    openPost: { openRedditURL(post.permalink) },
                    reportPost: { openRedditURL(post.reportURL ?? post.permalink) },
                    hidePost: {
                        AppHaptics.notification(.success)
                        withAnimation(.smooth(duration: 0.25)) {
                            redditFeedViewModel.hide(post)
                        }
                    }
                )
                .transition(.opacity.combined(with: .move(edge: .bottom)))
                .task {
                    await redditFeedViewModel.loadMoreIfNeeded(currentPost: post)
                }
            }

            if redditFeedViewModel.isLoadingMore {
                ProgressView("Loading more community posts")
                    .font(.caption)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, AppSpacing.sm)
            }

            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Label("Reddit community content", systemImage: "person.3")
                    .font(.caption.weight(.semibold))
                Text("Go For Launch is not affiliated with or endorsed by Reddit. Full comment threads are available only on Reddit.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                NavigationLink {
                    RedditContentSupportView()
                } label: {
                    Label("Content concerns and support", systemImage: "questionmark.circle")
                        .font(.subheadline.weight(.semibold))
                }
            }
            .padding(.horizontal, AppSpacing.xxs)
        }
        .animation(.smooth(duration: 0.25), value: redditFeedViewModel.sort)
    }

    private var missionSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            SectionHeading(title: "Mission updates")

            if missionUpdates.isEmpty {
                AppCard {
                    Label("No mission changes available", systemImage: "checkmark.circle")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else {
                ForEach(missionUpdates) { launch in
                    NavigationLink(value: launch.id) {
                        MissionUpdateCard(launch: launch)
                    }
                    .buttonStyle(PremiumPressButtonStyle())
                }
                .navigationDestination(for: UUID.self) { id in
                    if let launch = launchesViewModel.launches.first(where: { $0.id == id }) {
                        LaunchDetailView(launch: launch)
                    }
                }
            }
        }
    }

    private var missionUpdates: [Launch] {
        let delayed = launchesViewModel.upcomingLaunches.filter { $0.status == .delayed }
        let scheduled = launchesViewModel.upcomingLaunches
            .filter { $0.status == .scheduled }
            .prefix(2)
        let recent = launchesViewModel.previousLaunches.prefix(1)
        return Array((delayed + scheduled + recent).prefix(4))
    }

    private var sortBinding: Binding<RedditSort> {
        Binding(
            get: { redditFeedViewModel.sort },
            set: { sort in
                AppHaptics.selection()
                Task { await redditFeedViewModel.select(sort) }
            }
        )
    }

    private var topPeriodBinding: Binding<RedditTopPeriod> {
        Binding(
            get: { redditFeedViewModel.topPeriod },
            set: { period in
                AppHaptics.selection()
                Task { await redditFeedViewModel.selectTopPeriod(period) }
            }
        )
    }

    private func openRedditURL(_ url: URL) {
        guard let webURL = validatedRedditURL(url) else { return }
        AppHaptics.impact()
        guard let appURL = URL(string: "reddit://reddit.com\(webURL.path)") else {
            UIApplication.shared.open(webURL)
            return
        }

        UIApplication.shared.open(appURL, options: [:]) { opened in
            if !opened {
                UIApplication.shared.open(webURL)
            }
        }
    }

    private func validatedRedditURL(_ url: URL) -> URL? {
        guard url.scheme?.lowercased() == "https",
              let host = url.host?.lowercased(),
              host == "reddit.com"
                || host.hasSuffix(".reddit.com")
                || host == "redd.it"
                || host.hasSuffix(".redd.it") else {
            return nil
        }
        return url
    }
}
