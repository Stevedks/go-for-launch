import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable {
    case dark
    case light
    case system

    static let storageKey = "appAppearance"

    var id: Self { self }

    var title: String {
        rawValue.capitalized
    }

    var symbol: String {
        switch self {
        case .dark: "moon.fill"
        case .light: "sun.max.fill"
        case .system: "circle.lefthalf.filled"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .dark: .dark
        case .light: .light
        case .system: nil
        }
    }
}
