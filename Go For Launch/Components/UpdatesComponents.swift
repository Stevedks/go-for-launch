import SwiftUI

struct OfficialSpaceXUpdatesCard: View {
    let viewModel: SpaceXFeedViewModel

    var body: some View {
        AppCard {
            HStack(spacing: AppSpacing.md) {
                Image(systemName: "antenna.radiowaves.left.and.right")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(AppColors.accent)
                    .frame(width: 44, height: 44)
                    .background(
                        AppColors.accent.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                    )
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                    Text("Official SpaceX Updates")
                        .font(.headline)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens posts from the verified SpaceX account on X")
    }

    private var subtitle: String {
        switch viewModel.state {
        case .loading: "Loading verified-account posts"
        case .sample: "Sample Data · offline preview"
        case .offline: "Cached posts available offline"
        case .rateLimited: "Temporarily rate limited"
        case .error: "Official updates currently unavailable"
        case .empty: "No official posts available"
        case .loaded: "Verified @SpaceX account on X"
        }
    }
}

struct RedditPostCard: View {
    let post: RedditPost
    let openPost: () -> Void
    let reportPost: () -> Void
    let hidePost: () -> Void

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack(alignment: .top, spacing: AppSpacing.md) {
                    if let mediaURL = safeMediaURL {
                        AsyncImage(url: mediaURL) { phase in
                            switch phase {
                            case .success(let image):
                                image.resizable().scaledToFill()
                            case .empty:
                                ProgressView()
                            case .failure:
                                thumbnailFallback
                            @unknown default:
                                thumbnailFallback
                            }
                        }
                        .frame(width: 84, height: 84)
                        .background(AppColors.elevatedSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(alignment: .bottomTrailing) {
                            if let mediaKind = post.mediaKind {
                                Image(systemName: mediaKind.symbol)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(6)
                                    .background(.black.opacity(0.72), in: Circle())
                                    .padding(5)
                            }
                        }
                        .accessibilityLabel(mediaAccessibilityLabel)
                    }

                    VStack(alignment: .leading, spacing: AppSpacing.xs) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("REDDIT COMMUNITY")
                                    .font(.caption2.weight(.bold))
                                    .tracking(0.55)
                                    .foregroundStyle(AppColors.accent)
                                Text("r/\(post.subreddit) · u/\(post.author)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            postMenu
                        }

                        Button(action: openPost) {
                            Text(post.title)
                                .font(.headline)
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .buttonStyle(.plain)

                        HStack(spacing: AppSpacing.xs) {
                            if let flair = post.flairText, !flair.isEmpty {
                                Text(flair)
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(AppColors.accent.opacity(0.1), in: Capsule())
                            }
                            if post.isSpoiler {
                                Label("Spoiler", systemImage: "eye.slash")
                                    .font(.caption2.weight(.semibold))
                            }
                            if post.mediaKind == .video {
                                Label("Video", systemImage: "play.rectangle")
                                    .font(.caption2.weight(.semibold))
                            }
                        }
                    }
                }

                HStack(spacing: AppSpacing.md) {
                    Text(post.createdAt, format: .relative(presentation: .named))
                    Label(post.score.formatted(), systemImage: "arrow.up")
                        .accessibilityLabel("\(post.score) score")
                    Label(post.commentCount.formatted(), systemImage: "bubble.left")
                        .accessibilityLabel("\(post.commentCount) comments")
                    Spacer()
                    Button(action: openPost) {
                        Image(systemName: "arrow.up.right")
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(AppColors.accent)
                    .accessibilityLabel("Open on Reddit")
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: openPost)
        .accessibilityElement(children: .contain)
        .accessibilityHint("Opens this Reddit community post")
    }

    private var thumbnailFallback: some View {
        Image(systemName: "photo")
            .foregroundStyle(.secondary)
    }

    private var safeMediaURL: URL? {
        guard !post.isNSFW, !post.isSpoiler else { return nil }
        return post.previewURL ?? post.thumbnailURL
    }

    private var mediaAccessibilityLabel: String {
        switch post.mediaKind {
        case .video: "Video preview. Video does not autoplay."
        case .gallery: "Gallery preview"
        case .image: "Post image"
        case nil: "Post thumbnail"
        }
    }

    private var postMenu: some View {
        Menu {
            Button(action: openPost) {
                Label("Open on Reddit", systemImage: "arrow.up.right")
            }
            Button(action: reportPost) {
                Label("Report Content", systemImage: "exclamationmark.bubble")
            }
            Button(role: .destructive, action: hidePost) {
                Label("Hide Post", systemImage: "eye.slash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Post actions")
    }
}

struct RedditFeedStateCard: View {
    let state: RedditFeedLoadState
    let retry: () -> Void

    var body: some View {
        switch state {
        case .loading:
            VStack(spacing: AppSpacing.md) {
                LoadingCard()
                LoadingCard().opacity(0.72)
            }
            .accessibilityLabel("Loading Reddit posts")
        case .preview:
            Label("Preview Data · no Reddit request was made", systemImage: "hammer")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        case .notConfigured:
            stateCard(
                symbol: "lock.shield",
                title: "Reddit access not configured",
                message: "Posts remain disabled until Reddit approves access and the secure backend is enabled."
            )
        case .authenticationRequired:
            stateCard(
                symbol: "key.slash",
                title: "Reddit authentication required",
                message: "The approved backend could not authenticate with Reddit.",
                showRetry: true
            )
        case .empty:
            stateCard(
                symbol: "tray",
                title: "No community posts",
                message: "Reddit returned no posts for this selection."
            )
        case .rateLimited:
            stateCard(
                symbol: "hourglass",
                title: "Reddit rate limit reached",
                message: "Please wait before requesting more community posts.",
                showRetry: true
            )
        case .error(let message):
            stateCard(
                symbol: "exclamationmark.triangle",
                title: "Reddit unavailable",
                message: message,
                showRetry: true
            )
        case .offline(let updatedAt):
            if let updatedAt {
                Label(
                    "Offline · cached Reddit posts from \(updatedAt.formatted(date: .abbreviated, time: .shortened))",
                    systemImage: "wifi.slash"
                )
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                stateCard(
                    symbol: "wifi.slash",
                    title: "Reddit unavailable offline",
                    message: "No cached community posts are available.",
                    showRetry: true
                )
            }
        case .loaded:
            EmptyView()
        }
    }

    private func stateCard(
        symbol: String,
        title: String,
        message: String,
        showRetry: Bool = false
    ) -> some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Image(systemName: symbol)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(AppColors.accent)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if showRetry {
                    Button("Try Again", action: retry)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                }
            }
        }
    }
}

private extension RedditMediaKind {
    var symbol: String {
        switch self {
        case .image: "photo"
        case .gallery: "rectangle.stack"
        case .video: "play.fill"
        }
    }
}

struct MissionUpdateCard: View {
    let launch: Launch

    var body: some View {
        AppCard {
            HStack(alignment: .top, spacing: AppSpacing.md) {
                Image(systemName: launch.status.symbol)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(AppColors.accent)
                    .frame(width: 38, height: 38)
                    .background(
                        AppColors.accent.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                    )
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: AppSpacing.xs) {
                    HStack {
                        Text(launch.status.rawValue)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(AppColors.accent)
                        Spacer()
                        if launch.dataSource == .sample {
                            SampleDataBadge()
                        }
                    }
                    Text(launch.name)
                        .font(.headline)
                    Text(updateText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(launch.scheduledAt, format: .dateTime.month(.abbreviated).day().year().hour().minute())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var updateText: String {
        switch launch.status {
        case .delayed:
            "The mission schedule is currently marked delayed."
        case .successful:
            "The mission is recorded as successfully completed."
        case .scheduled:
            "The mission remains scheduled from \(launch.site)."
        }
    }
}
