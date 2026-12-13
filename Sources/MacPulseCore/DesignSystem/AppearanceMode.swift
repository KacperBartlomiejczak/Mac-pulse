import Foundation
import SwiftUI

/// Tryb wyglądu aplikacji.
public enum AppearanceMode: String, CaseIterable, Identifiable, Sendable {
    /// Ciemny, gamingowy styl z fioletowo-niebieskim gradientem (domyślny).
    case gaming
    /// Przezroczyste, minimalistyczne okno w duchu natywnego macOS (wg systemu).
    case translucent
    /// Jasny, minimalistyczny styl w duchu natywnego macOS.
    case light

    public var id: String { rawValue }

    public static let defaultsKey = "MacPulse.appearance.mode"

    /// Aktualny tryb zapisany w `UserDefaults.standard` (bezpieczne z dowolnego wątku).
    public static var current: AppearanceMode {
        UserDefaults.standard.string(forKey: defaultsKey).flatMap(AppearanceMode.init(rawValue:)) ?? .translucent
    }

    public var isTranslucent: Bool {
        switch self {
        case .gaming:
            false
        case .translucent, .light:
            true
        }
    }

    public var title: String {
        switch self {
        case .gaming:
            L10n.text("Gamingowy", en: "Gaming Dark")
        case .translucent:
            L10n.text("Minimalistyczny", en: "Minimalist")
        case .light:
            L10n.text("Minimalistyczny Jasny", en: "Minimalist Light")
        }
    }

    public var description: String {
        switch self {
        case .gaming:
            L10n.text("Ciemny motyw z gradientem i poświatą", en: "Dark theme with purple-blue gradient and glow")
        case .translucent:
            L10n.text("Szklane okno, minimalizm, jasny/ciemny wg systemu", en: "Translucent macOS glass, follows system theme")
        case .light:
            L10n.text("Jasne, minimalistyczne szkło w stylu macOS", en: "Clean light minimalist macOS glass theme")
        }
    }

    public var systemImage: String {
        switch self {
        case .gaming: "gamecontroller.fill"
        case .translucent: "macwindow"
        case .light: "sun.max.fill"
        }
    }

    /// `nil` oznacza podążanie za ustawieniem systemu.
    public var preferredColorScheme: ColorScheme? {
        switch self {
        case .gaming: .dark
        case .translucent: nil
        case .light: .light
        }
    }

    public var next: AppearanceMode {
        switch self {
        case .gaming: .translucent
        case .translucent: .light
        case .light: .gaming
        }
    }
}
