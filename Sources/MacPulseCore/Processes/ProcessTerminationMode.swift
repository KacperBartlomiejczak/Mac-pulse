import Foundation

public enum ProcessTerminationMode: String, Sendable, Equatable {
    case graceful
    case force

    public var title: String {
        switch self {
        case .graceful:
            return L10n.text("Zakończ proces", en: "Quit Process")
        case .force:
            return L10n.text("Wymuś zakończenie", en: "Force Quit")
        }
    }
}
