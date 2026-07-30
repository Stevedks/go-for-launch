import SwiftUI

struct LaunchesView: View {
    let viewModel: LaunchesViewModel
    @State private var appeared = false

    var body: some View {
        Group {
            if viewModel.state == .loading && viewModel.launches.isEmpty {
                loadingView
            } else if case .error(let message) = viewModel.state, viewModel.launches.isEmpty {
                errorView(message)
            } else if viewModel.state == .empty {
                emptyView
            } else {
                launchContent
            }
        }
        .background(PremiumBackground())
        .scrollIndicators(.hidden)
        .navigationTitle("Launches")
        .animation(.smooth(duration: 0.35), value: viewModel.state)
        .task {
            await viewModel.loadIfNeeded()
            appeared = true
        }
    }

    private var launchContent: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppSpacing.lg) {
                stateBanner
                    .transition(.move(edge: .top).combined(with: .opacity))

                if let nextLaunch = viewModel.nextLaunch {
                    NavigationLink {
                        LaunchDetailView(launch: nextLaunch)
                    } label: {
                        FeaturedLaunchCard(launch: nextLaunch)
                    }
                    .buttonStyle(PremiumPressButtonStyle())
                    .premiumEntrance(appeared, delay: 0.04)
                }

                if !viewModel.upcomingLaunches.isEmpty {
                    launchSection(title: "Upcoming", launches: viewModel.upcomingLaunches)
                }
                if !viewModel.previousLaunches.isEmpty {
                    launchSection(title: "Previous", launches: viewModel.previousLaunches)
                }

                Link(destination: URL(string: "https://thespacedevs.com/")!) {
                    Label("Launch data provided by The Space Devs · Launch Library 2", systemImage: "arrow.up.right.square")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
                .padding(.horizontal, AppSpacing.xxs)
                .padding(.vertical, AppSpacing.sm)
                .contentShape(Rectangle())
            }
            .padding(AppSpacing.screen)
        }
        .refreshable {
            AppHaptics.impact()
            await viewModel.refresh()
            AppHaptics.notification(.success)
        }
    }

    @ViewBuilder
    private var stateBanner: some View {
        switch viewModel.state {
        case .offlineCache(let updatedAt):
            LaunchDataBanner(
                icon: "icloud.slash",
                title: "Offline · Showing saved launches",
                detail: "Last updated \(updatedAt.formatted(.relative(presentation: .named)))"
            )
        case .sampleFallback:
            LaunchDataBanner(
                icon: "wifi.slash",
                title: "Offline · Sample Data",
                detail: "Live and cached launch data are unavailable."
            )
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private func launchSection(title: String, launches: [Launch]) -> some View {
        SectionHeading(title: title)
            .padding(.top, 4)

        AppCard {
            VStack(spacing: 0) {
                ForEach(Array(launches.enumerated()), id: \.element.id) { index, launch in
                    NavigationLink {
                        LaunchDetailView(launch: launch)
                    } label: {
                        LaunchRow(launch: launch)
                    }
                    .buttonStyle(PremiumPressButtonStyle())

                    if index < launches.count - 1 {
                        Divider()
                            .padding(.vertical, 12)
                    }
                }
            }
        }
    }

    private var loadingView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    EyebrowText(text: "Mission control")
                    Text("Loading launches")
                        .font(.largeTitle.weight(.bold))
                        .tracking(-0.7)
                }
                LoadingCard()
                LoadingCard()
                    .opacity(0.72)
                HStack(spacing: AppSpacing.sm) {
                    ProgressView()
                    Text("Connecting to Launch Library 2…")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(AppSpacing.screen)
        }
        .accessibilityElement(children: .combine)
    }

    private var emptyView: some View {
        ContentUnavailableView {
            Label("No Launches Found", systemImage: "airplane.departure")
        } description: {
            Text("The launch service returned no upcoming or previous SpaceX missions.")
        } actions: {
            Button("Refresh") {
                AppHaptics.impact()
                Task { await viewModel.refresh(showLoading: true) }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func errorView(_ message: String) -> some View {
        ContentUnavailableView {
            Label("Launches Unavailable", systemImage: "exclamationmark.icloud")
        } description: {
            Text(message)
        } actions: {
            Button("Try Again") {
                AppHaptics.impact()
                Task { await viewModel.refresh(showLoading: true) }
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

struct LaunchDataBanner: View {
    let icon: String
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: AppSpacing.md) {
            Image(systemName: icon)
                .foregroundStyle(AppColors.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(AppSpacing.md)
        .background(AppColors.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct LaunchDetailView: View {
    let launch: Launch
    @State private var notificationService = LaunchNotificationService()
    @State private var safariURL: URL?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                missionHeader
                missionDetails
                missionOverview
                if !launch.timeline.isEmpty {
                    missionTimeline
                }
                actionButtons
            }
            .padding(AppSpacing.screen)
        }
        .background(PremiumBackground())
        .scrollIndicators(.hidden)
        .navigationTitle("Mission")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await notificationService.refreshStatus(for: launch)
        }
        .animation(.smooth(duration: 0.3), value: notificationService.isScheduled)
        .sheet(
            isPresented: Binding(
                get: { safariURL != nil },
                set: { if !$0 { safariURL = nil } }
            )
        ) {
            if let safariURL {
                SafariView(url: safariURL)
                    .ignoresSafeArea()
            }
        }
        .alert(
            "Notification",
            isPresented: Binding(
                get: { notificationService.message != nil },
                set: { if !$0 { notificationService.message = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(notificationService.message ?? "")
        }
    }

    private var missionHeader: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        StatusBadge(status: launch.status)
                        Spacer()
                        if launch.dataSource == .sample {
                            SampleDataBadge()
                        }
                    }
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        StatusBadge(status: launch.status)
                        if launch.dataSource == .sample {
                            SampleDataBadge()
                        }
                    }
                }
                Text(launch.name)
                    .font(.largeTitle.weight(.bold))
                    .tracking(-0.75)
                if launch.missionPatchURL != nil {
                    MissionPatchView(url: launch.missionPatchURL, size: 88)
                }
                Text("\(launch.provider) · \(launch.vehicle)")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                if launch.isUpcoming {
                    CountdownView(date: launch.scheduledAt)
                        .transition(.opacity)
                }
            }
        }
    }

    private var missionDetails: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                Text("Mission details")
                    .font(.title3.bold())
                DetailRow(
                    icon: "calendar",
                    title: "Scheduled date",
                    value: launch.scheduledAt.formatted(.dateTime.weekday(.wide).month(.wide).day().year())
                )
                DetailRow(
                    icon: "clock",
                    title: "Local time",
                    value: launch.scheduledAt.formatted(.dateTime.hour().minute().timeZone())
                )
                if let rocketFamily = launch.rocketFamily {
                    DetailRow(icon: "point.3.connected.trianglepath.dotted", title: "Rocket family", value: rocketFamily)
                }
                if let historicalContext = launch.historicalContext {
                    DetailRow(icon: "number", title: "Launch history", value: historicalContext)
                }
                DetailRow(icon: "airplane", title: "Vehicle", value: launch.vehicle)
                DetailRow(icon: "shippingbox", title: "Payload", value: launch.payloadName ?? "Not available")
                DetailRow(icon: "tag", title: "Payload type", value: launch.payloadType ?? "Not available")
                if let boosterSerial = launch.boosterSerial {
                    DetailRow(icon: "arrow.up.circle", title: "Booster serial", value: boosterSerial)
                }
                if let boosterFlightNumber = launch.boosterFlightNumber {
                    DetailRow(
                        icon: "arrow.trianglehead.2.clockwise.rotate.90",
                        title: "Booster flight",
                        value: "Flight \(boosterFlightNumber)"
                    )
                }
                DetailRow(icon: "building.2", title: "Launch provider", value: launch.provider)
                DetailRow(icon: "mappin.and.ellipse", title: "Launch site", value: launch.site)
            }
        }
    }

    private var missionOverview: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Mission overview")
                    .font(.title3.bold())
                Text(launch.mission)
                    .foregroundStyle(.secondary)
                Text(launch.dataSource == .sample ? "Fictional mission information · Sample Data" : "Source: Launch Library 2")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var missionTimeline: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                HStack {
                    Text("Mission timeline")
                        .font(.title3.bold())
                    Spacer()
                    if launch.dataSource == .sample {
                        Text("SAMPLE DATA")
                            .font(.caption2.bold())
                            .foregroundStyle(.secondary)
                    }
                }
                MissionTimeline(events: launch.timeline)
            }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                AppHaptics.impact()
                safariURL = launch.officialStreamURL
            } label: {
                Label("Watch Official Stream", systemImage: "play.rectangle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(launch.officialStreamURL == nil)
            .accessibilityHint(
                launch.officialStreamURL == nil
                    ? "No stream URL was supplied for this mission"
                    : "Opens the stream URL supplied by the launch data source"
            )

            Text(
                launch.officialStreamURL == nil
                    ? "No official stream URL supplied"
                    : launch.dataSource == .sample ? "Placeholder official-stream URL" : "Stream URL supplied by Launch Library 2"
            )
            .font(.caption)
            .foregroundStyle(.secondary)

            if launch.isUpcoming {
                Button {
                    AppHaptics.selection()
                    Task {
                        if notificationService.isScheduled {
                            await notificationService.cancel(for: launch)
                        } else {
                            await notificationService.requestAndSchedule(for: launch)
                        }
                    }
                } label: {
                    Label(
                        notificationService.isScheduled ? "Cancel Notification" : "Notify Me",
                        systemImage: notificationService.isScheduled ? "bell.slash.fill" : "bell.fill"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(notificationService.isWorking)
                .contentTransition(.symbolEffect(.replace))

                Text("Schedules a local test notification for this launch.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
