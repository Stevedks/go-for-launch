import SwiftUI

struct RedditContentSupportView: View {
    private let redditHelpURL = URL(
        string: "https://support.reddithelp.com/hc/en-us/requests/new"
    )!

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                Image(systemName: "exclamationmark.bubble")
                    .font(.title.weight(.semibold))
                    .foregroundStyle(AppColors.accent)
                    .frame(width: 56, height: 56)
                    .background(
                        AppColors.accent.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                    .accessibilityHidden(true)

                Text("Content concerns")
                    .font(.largeTitle.weight(.bold))
                    .tracking(-0.7)

                Text("Community posts are created and moderated on Reddit. Use a post’s menu to open it on Reddit and access Reddit’s reporting tools.")
                    .foregroundStyle(.secondary)

                Text("Hiding a post removes it only from this device. Go For Launch does not submit reports, moderate Reddit, or display full comment threads.")
                    .foregroundStyle(.secondary)

                Link(destination: redditHelpURL) {
                    Label("Contact Reddit Support", systemImage: "arrow.up.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Text("Go For Launch is independent and is not affiliated with or endorsed by Reddit.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(AppSpacing.screen)
        }
        .background(PremiumBackground())
        .navigationTitle("Support")
        .navigationBarTitleDisplayMode(.inline)
    }
}
