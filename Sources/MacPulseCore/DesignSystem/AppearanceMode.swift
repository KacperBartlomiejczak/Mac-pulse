import Foundation
import SwiftUI

/// Tryb wyglądu aplikacji.
public enum AppearanceMode: String, CaseIterable, Identifiable, Sendable {
    /// Ciemny, gamingowy styl z fioletowo-niebieskim gradientem (domyślny).
    case gaming
    /// Przezroczyste, minimalistyczne okno w duchu natywnego macOS.
    case translucent

    public var id: String { rawValue }

    public static let defaultsKey = "MacPulse.appearance.mode"

    /// Aktualny tryb zapisany w `UserDefaults.standard` (bezpieczne z dowolnego wątku).
    public static var current: AppearanceMode {
        UserDefaults.standard.string(forKey: defaultsKey).flatMap(AppearanceMode.init(rawValue:)) ?? .gaming
    }

    public var title: String {
        switch self {
        case .gaming: "Gamingowy"
        case .translucent: "Przezroczysty macOS"
        }
    }

    public var description: String {
        switch self {
        case .gaming: "Ciemny motyw z gradientem i poświatą"
        case .translucent: "Szklane okno, minimalizm, jasny/ciemny wg systemu"
        }
    }

    public var systemImage: String {
        switch self {
        case .gaming: "gamecontroller.fill"
        case .translucent: "macwindow"
        }
    }

    /// `nil` oznacza podążanie za ustawieniem systemu.
    public var preferredColorScheme: ColorScheme? {
        switch self {
        case .gaming: .dark
        case .translucent: nil
        }
    }

    public var next: AppearanceMode {
        self == .gaming ? .translucent : .gaming
    }
}
