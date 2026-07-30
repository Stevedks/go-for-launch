import SwiftUI
import UIKit

enum AppSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 10
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let screen: CGFloat = 20
}

enum AppColors {
    static let accent = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.34, green: 0.65, blue: 0.92, alpha: 1)
                : UIColor(red: 0.06, green: 0.30, blue: 0.54, alpha: 1)
        }
    )
    static let background = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.015, green: 0.018, blue: 0.022, alpha: 1)
                : UIColor.systemGroupedBackground
        }
    )
    static let surface = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.055, green: 0.06, blue: 0.07, alpha: 1)
                : UIColor.secondarySystemGroupedBackground
        }
    )
    static let elevatedSurface = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.095, green: 0.102, blue: 0.115, alpha: 1)
                : UIColor.tertiarySystemGroupedBackground
        }
    )
    static let hairline = Color.primary.opacity(0.09)
}

enum AppHaptics {
    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func impact() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func notification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}

struct PremiumBackground: View {
    var body: some View {
        AppColors.background
        .ignoresSafeArea()
    }
}

struct EyebrowText: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.caption2.weight(.bold))
            .tracking(1.4)
            .foregroundStyle(AppColors.accent)
    }
}

struct PremiumPressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.985 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(reduceMotion ? nil : .snappy(duration: 0.16), value: configuration.isPressed)
    }
}

struct LoadingCard: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPulsing = false

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    RoundedRectangle(cornerRadius: 7)
                        .frame(width: 108, height: 18)
                    Spacer()
                    Capsule()
                        .frame(width: 72, height: 24)
                }
                RoundedRectangle(cornerRadius: 8)
                    .frame(height: 30)
                HStack(spacing: AppSpacing.sm) {
                    ForEach(0..<4, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 12)
                            .frame(height: 62)
                    }
                }
                RoundedRectangle(cornerRadius: 7)
                    .frame(width: 190, height: 16)
            }
            .foregroundStyle(.quaternary)
            .redacted(reason: .placeholder)
        }
        .opacity(isPulsing ? 0.62 : 1)
        .animation(
            reduceMotion ? nil : .easeInOut(duration: 1.15).repeatForever(autoreverses: true),
            value: isPulsing
        )
        .onAppear {
            if !reduceMotion {
                isPulsing = true
            }
        }
        .accessibilityHidden(true)
    }
}

extension View {
    func premiumEntrance(_ appeared: Bool, delay: Double = 0) -> some View {
        modifier(PremiumEntranceModifier(appeared: appeared, delay: delay))
    }
}

private struct PremiumEntranceModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let appeared: Bool
    let delay: Double

    func body(content: Content) -> some View {
        content
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared || reduceMotion ? 0 : 8)
            .animation(
                reduceMotion ? .easeOut(duration: 0.15) : .snappy(duration: 0.42).delay(delay),
                value: appeared
            )
    }
}
