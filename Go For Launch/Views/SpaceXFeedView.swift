import SwiftUI
import UIKit

struct SpaceXFeedView: View {
    let viewModel: SpaceXFeedViewModel
    @State private var appeared = false

    var body: some View {
        ScrollView {
            LazyVStack(spacing: AppSpacing.md) {
                stateBanner

                if viewModel.state == .loading {
                    SpaceXFeedSkeleton()
                } else if viewModel.posts.isEmpty {
                    emptyState
                } else {
                    ForEach(Array(viewModel.posts.enumerated()), id: \.element.id) { index, post in
                        Button {
                            AppHaptics.impact()
                            open(post)
                        } label: {
                            SpaceXPostCard(post: post)
                                .multilineTextAlignment(.leading)
                        }
                        .buttonStyle(PremiumPressButtonStyle())
                        .premiumEntrance(appeared, delay: Double(index) * 0.045)
                        .accessibilityLabel("Post by \(post.author.name). \(post.text)")
                    }
                }
            }
            .padding(AppSpacing.screen)
        }
        .background(PremiumBackground())
        .scrollIndicators(.hidden)
        .navigationTitle("SpaceX Updates")
        .refreshable {
            await viewModel.refresh()
        }
        .task {
            await viewModel.loadIfNeeded()
        }
        .onAppear {
            appeared = true
        }
    }

    @ViewBuilder
    private var stateBanner: some View {
        switch viewModel.state {
        case .sample:
            HStack {
                SampleDataBadge()
                Spacer()
                Text("Offline development feed")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        case .offline(let updatedAt):
            Label(
                "Offline · Updated \(updatedAt.formatted(.relative(presentation: .named)))",
                systemImage: "wifi.slash"
            )
            .font(.caption.weight(.medium))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        switch viewModel.state {
        case .empty:
            SpaceXFeedStateCard(
                symbol: "tray",
                title: "No updates",
                message: "No posts were returned. Pull to refresh and check again."
            )
        case .rateLimited(let retryAfter):
            SpaceXFeedStateCard(
                symbol: "hourglass",
                title: "Rate limit reached",
                message: retryAfter.map {
                    "X asked us to wait. Try again after \($0.formatted(date: .omitted, time: .shortened))."
                } ?? "X asked us to wait before requesting more posts.",
                actionTitle: "Try Again",
                action: { Task { await viewModel.refresh() } }
            )
        case .error(let message):
            SpaceXFeedStateCard(
                symbol: "exclamationmark.triangle",
                title: "Updates unavailable",
                message: message,
                actionTitle: "Try Again",
                action: { Task { await viewModel.refresh() } }
            )
        default:
            EmptyView()
        }
    }

    private func open(_ post: SpaceXPost) {
        guard !post.isSample else {
            UIApplication.shared.open(post.permalink)
            return
        }

        let appURL = URL(string: "twitter://status?id=\(post.id)")!
        UIApplication.shared.open(appURL, options: [:]) { success in
            if !success {
                UIApplication.shared.open(post.permalink)
            }
        }
    }
}
