import SwiftUI

struct AppearanceSettingsView: View {
    @AppStorage(AppAppearance.storageKey)
    private var storedAppearance = AppAppearance.dark.rawValue

    var body: some View {
        List {
            Section {
                ForEach(AppAppearance.allCases) { appearance in
                    Button {
                        storedAppearance = appearance.rawValue
                        AppHaptics.selection()
                    } label: {
                        HStack(spacing: AppSpacing.md) {
                            Image(systemName: appearance.symbol)
                                .foregroundStyle(AppColors.accent)
                                .frame(width: 28)
                                .accessibilityHidden(true)
                            Text(appearance.title)
                                .foregroundStyle(.primary)
                            Spacer()
                            if selectedAppearance == appearance {
                                Image(systemName: "checkmark")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(AppColors.accent)
                                    .accessibilityHidden(true)
                            }
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PremiumPressButtonStyle())
                    .accessibilityAddTraits(
                        selectedAppearance == appearance ? .isSelected : []
                    )
                }
            } footer: {
                Text("System follows your iPhone’s current appearance.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(PremiumBackground())
        .navigationTitle("Appearance")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var selectedAppearance: AppAppearance {
        AppAppearance(rawValue: storedAppearance) ?? .dark
    }
}
