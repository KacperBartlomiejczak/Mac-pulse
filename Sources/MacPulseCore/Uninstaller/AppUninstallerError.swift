import Foundation

public enum AppUninstallerError: LocalizedError, Sendable {
    case protectedApp
    case appIsRunning
    case appManagementPermissionRequired
    /// Użytkownik zamknął okno z prośbą o hasło administratora.
    case authorizationCancelled
    case trashFailed(String)

    /// Czy błąd systemu oznacza brak uprawnień (np. brak zgody „Zarządzanie aplikacjami”).
    static func isPermissionDenied(_ error: Error) -> Bool {
        let nsError = error as NSError
        if nsError.domain == NSCocoaErrorDomain,
           [NSFileWriteNoPermissionError, NSFileReadNoPermissionError].contains(nsError.code) {
            return true
        }
        if nsError.domain == NSPOSIXErrorDomain,
           [Int(EPERM), Int(EACCES)].contains(nsError.code) {
            return true
        }
        if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? Error {
            return isPermissionDenied(underlying)
        }
        return false
    }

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
        case .appManagementPermissionRequired:
            return L10n.text(
                "macOS zablokował usunięcie aplikacji. Włącz MacPulse w Ustawieniach systemowych → Prywatność i ochrona → Zarządzanie aplikacjami, a potem spróbuj ponownie.",
                en: "macOS blocked removing the app. Turn on MacPulse in System Settings → Privacy & Security → App Management, then try again."
            )
        case .authorizationCancelled:
            return L10n.text(
                "Anulowano. Aplikacja nie została usunięta.",
                en: "Cancelled. The app was not removed."
            )
        case .trashFailed(let detail):
            return L10n.text(
                "Nie udało się przenieść aplikacji do Kosza: \(detail)",
                en: "Could not move the app to Trash: \(detail)"
            )
        }
    }
}
