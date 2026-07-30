import SwiftUI

struct MoreView: View {
    @State private var appeared = false

    var body: some View {
        List {
            Section("Preferences") {
                NavigationLink {
                    AppearanceSettingsView()
                } label: {
                    MoreRow(
                        title: "Appearance",
                        subtitle: "Dark, Light, or System",
                        symbol: "circle.lefthalf.filled"
                    )
                }
                .buttonStyle(PremiumPressButtonStyle())
            }

            Section {
                NavigationLink {
                    InfoPage(
                        title: "About",
                        symbol: "airplane.departure",
                        paragraphs: [
                            "Go For Launch is a concept app for following launch schedules, spaceflight news, and sample market information in one focused place.",
                            "This first visual foundation uses local, fictional sample data only."
                        ]
                    )
                } label: {
                    MoreRow(title: "About", subtitle: "The story behind the app", symbol: "info.circle.fill")
                }
                .buttonStyle(PremiumPressButtonStyle())

                NavigationLink {
                    InfoPage(
                        title: "Sources",
                        symbol: "books.vertical",
                        paragraphs: [
                            "SpaceX launch data is provided by The Space Devs through Launch Library 2 (LL2).",
                            "SpaceX Updates is designed to display unmodified posts from the official @SpaceX account through X API v2. Until a secure backend is configured, that feed is clearly labelled Sample Data.",
                            "Community posts are designed to come from Reddit’s official OAuth Data API through an approved, app-owned backend. No Reddit webpage is scraped.",
                            "Market and portfolio content uses clearly identified fallback data when its configured source is unavailable. Launch sample data is retained for previews and offline fallback."
                        ]
                    )
                } label: {
                    MoreRow(title: "Sources", subtitle: "Data and attribution", symbol: "books.vertical.fill")
                }
                .buttonStyle(PremiumPressButtonStyle())

                NavigationLink {
                    InfoPage(
                        title: "Privacy",
                        symbol: "hand.raised",
                        paragraphs: [
                            "This version does not create accounts, collect personal information, track activity, or transmit data.",
                            "The Launches screen requests public launch data from Launch Library 2. Its latest successful response is cached locally for offline use.",
                            "When enabled through a secure backend, SpaceX Updates requests public posts from X. The latest successful response is cached locally; X API credentials are never stored in the app.",
                            "After Reddit approval and backend configuration, the Community section temporarily caches recent public posts for offline viewing. Locally hidden post identifiers remain on this device."
                        ]
                    )
                } label: {
                    MoreRow(title: "Privacy", subtitle: "How your data is handled", symbol: "hand.raised.fill")
                }
                .buttonStyle(PremiumPressButtonStyle())

                NavigationLink {
                    InfoPage(
                        title: "Disclaimer",
                        symbol: "exclamationmark.shield",
                        paragraphs: [
                            "Go For Launch is an independent app and is not affiliated with, sponsored by, or endorsed by SpaceX.",
                            "Go For Launch is not affiliated with, sponsored by, or endorsed by Reddit. Reddit community content belongs to its respective authors and is governed by Reddit’s terms and moderation.",
                            "SpaceX and related marks belong to their respective owners. Financial content is fictional sample data and is not investment advice."
                        ]
                    )
                } label: {
                    MoreRow(title: "Disclaimer", subtitle: "Independent app information", symbol: "exclamationmark.shield.fill")
                }
                .buttonStyle(PremiumPressButtonStyle())
            }

            Section {
                LabeledContent("Launch data", value: "LL2 with offline fallback")
                LabeledContent("Version", value: "1.0")
            } header: {
                Text("App")
            } footer: {
                Text("Launch data provided by The Space Devs. SpaceX Updates is attributed to X and is currently Sample Data until the secure backend is configured.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(PremiumBackground())
        .navigationTitle("More")
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.smooth(duration: 0.35)) {
                appeared = true
            }
        }
    }
}

private struct MoreRow: View {
    let title: String
    let subtitle: String
    let symbol: String

    var body: some View {
        HStack(spacing: AppSpacing.md) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(AppColors.accent, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 3)
    }
}

private struct InfoPage: View {
    let title: String
    let symbol: String
    let paragraphs: [String]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                Image(systemName: symbol)
                    .font(.title.weight(.semibold))
                    .foregroundStyle(AppColors.accent)
                    .frame(width: 56, height: 56)
                    .background(AppColors.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityHidden(true)
                Text(title)
                    .font(.largeTitle.weight(.bold))
                    .tracking(-0.7)
                ForEach(paragraphs, id: \.self) { paragraph in
                    Text(paragraph)
                        .font(.body.leading(.loose))
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppSpacing.screen)
        }
        .background(PremiumBackground())
        .scrollIndicators(.hidden)
        .navigationBarTitleDisplayMode(.inline)
    }
}
