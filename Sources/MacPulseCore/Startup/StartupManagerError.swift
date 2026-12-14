import Foundation

public enum StartupManagerError: LocalizedError, Sendable {
    case notManageable
    case commandFailed(String)
    case trashFailed(String)

    public var errorDescription: String? {
        switch self {
        case .notManageable:
            return L10n.text(
                "Ten element wymaga uprawnień administratora lub zarządzania w Ustawieniach systemowych.",
                en: "This item requires administrator privileges or must be managed in System Settings."
            )
        case .commandFailed(let detail):
            return L10n.text(
                "Nie udało się zmienić stanu agenta: \(detail)",
                en: "Could not change agent state: \(detail)"
            )
        case .trashFailed(let detail):
            return L10n.text(
                "Nie udało się przenieść pliku do Kosza: \(detail)",
                en: "Could not move file to Trash: \(detail)"
            )
        }
    }
}
