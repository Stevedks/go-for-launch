import SwiftUI

struct SpaceXFeedPreview: View {
    let post: SpaceXPost

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack {
                    SpaceXAttribution(author: post.author, compact: true)
                    Spacer()
                    if post.isSample {
                        SampleDataBadge()
                    }
                }
                Text(post.text)
                    .font(.subheadline)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                HStack {
                    Text(post.publishedAt, format: .relative(presentation: .named))
                    Spacer()
                    Label("View on X", systemImage: "arrow.up.right")
                        .foregroundStyle(AppColors.accent)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the full SpaceX Updates feed")
    }
}

struct SpaceXPostCard: View {
    let post: SpaceXPost

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack(alignment: .top) {
                    SpaceXAttribution(author: post.author)
                    Spacer()
                    VStack(alignment: .trailing, spacing: AppSpacing.xs) {
                        Text("X")
                            .font(.headline.weight(.black))
                            .accessibilityLabel("Source: X")
                        if post.isSample {
                            SampleDataBadge()
                        }
                    }
                }

                Text(post.text)
                    .font(.body)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(post.media) { media in
                    SpaceXMediaPreview(media: media)
                }

                HStack(spacing: AppSpacing.md) {
                    Text(post.publishedAt, format: .dateTime.month(.abbreviated).day().hour().minute())
                    Spacer()
                    Text("View on X")
                        .foregroundStyle(AppColors.accent)
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                if let engagement = post.engagement {
                    SpaceXEngagementView(engagement: engagement)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityHint("Opens the original post on X")
    }
}

struct SpaceXFeedSkeleton: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulsing = false

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            ForEach(0..<3, id: \.self) { _ in
                AppCard {
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        HStack(spacing: AppSpacing.sm) {
                            Circle().frame(width: 40, height: 40)
                            VStack(alignment: .leading, spacing: 6) {
                                Capsule().frame(width: 104, height: 14)
                                Capsule().frame(width: 72, height: 11)
                            }
                        }
                        RoundedRectangle(cornerRadius: 6).frame(height: 16)
                        RoundedRectangle(cornerRadius: 6).frame(height: 16)
                        RoundedRectangle(cornerRadius: 6).frame(width: 190, height: 16)
                    }
                    .foregroundStyle(.quaternary)
                    .redacted(reason: .placeholder)
                }
            }
        }
        .opacity(pulsing ? 0.55 : 1)
        .animation(
            reduceMotion ? nil : .easeInOut(duration: 1.1).repeatForever(autoreverses: true),
            value: pulsing
        )
        .onAppear {
            if !reduceMotion {
                pulsing = true
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading SpaceX updates")
    }
}

struct SpaceXFeedStateCard: View {
    let symbol: String
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                Image(systemName: symbol)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(AppColors.accent)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let actionTitle, let action {
                    Button(actionTitle, action: action)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                }
            }
        }
    }
}

private struct SpaceXAttribution: View {
    let author: SpaceXPostAuthor
    var compact = false

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Group {
                if let url = author.profileImageURL {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        fallback
                    }
                } else {
                    fallback
                }
            }
            .frame(width: compact ? 30 : 40, height: compact ? 30 : 40)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 1) {
                Text(author.name)
                    .font(compact ? .subheadline.weight(.semibold) : .headline)
                Text("@\(author.username) on X")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var fallback: some View {
        Circle()
            .fill(AppColors.elevatedSurface)
            .overlay {
                Text("S")
                    .font(.subheadline.bold())
                    .foregroundStyle(AppColors.accent)
            }
    }
}

private struct SpaceXMediaPreview: View {
    let media: SpaceXPostMedia

    var body: some View {
        AsyncImage(url: media.previewURL) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
                    .transition(.opacity)
            case .empty:
                Rectangle()
                    .fill(AppColors.elevatedSurface)
                    .overlay { ProgressView() }
            case .failure:
                Rectangle()
                    .fill(AppColors.elevatedSurface)
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundStyle(.secondary)
                    }
            @unknown default:
                EmptyView()
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 210)
        .clipped()
        .overlay {
            if media.kind != .image {
                Image(systemName: "play.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .padding()
                    .background(.black.opacity(0.62), in: Circle())
                    .accessibilityHidden(true)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityLabel(media.altText ?? "\(media.kind.rawValue) preview")
    }
}

private struct SpaceXEngagementView: View {
    let engagement: SpaceXPostEngagement

    var body: some View {
        HStack(spacing: AppSpacing.lg) {
            metric("bubble.left", engagement.replies, "replies")
            metric("arrow.2.squarepath", engagement.reposts, "reposts")
            metric("heart", engagement.likes, "likes")
            metric("chart.bar", engagement.views, "views")
        }
        .font(.caption.monospacedDigit())
        .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private func metric(_ symbol: String, _ value: Int?, _ label: String) -> some View {
        if let value {
            Label(value.formatted(.number.notation(.compactName)), systemImage: symbol)
                .accessibilityLabel("\(value) \(label)")
        }
    }
}
