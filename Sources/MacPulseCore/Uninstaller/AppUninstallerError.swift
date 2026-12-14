import Foundation

public enum AppUninstallerError: LocalizedError, Sendable {
    case protectedApp
    case appIsRunning
    case trashFailed(String)

    public var errorDescription: String? {
        switch self {
        case .protectedApp:
            return L10n.text(
                "Tej aplikacji nie można odinstalować (aplikacja systemowa Apple lub MacPulse).",
                en: "This app cannot be uninstalled (Apple system app or MacPulse itself)."
            )
        case .appIsRunning:
            return L10n.text(
                "Aplikacja jest uruchomiona. Zamknij ją i spróbuj ponownie.",
                en: "The app is running. Quit it and try again."
            )
        case .trashFailed(let detail):
            return L10n.text(
                "Nie udało się przenieść aplikacji do Kosza: \(detail)",
                en: "Could not move the app to Trash: \(detail)"
            )
        }
    }
}
