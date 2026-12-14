import Foundation

/// Opis błędu systemowego w języku wybranym w aplikacji.
/// `error.localizedDescription` z Foundation jest zawsze w języku macOS, a nie aplikacji,
/// więc nie pokazujemy go w interfejsie: mapujemy typowe kody na własne teksty.
public enum SystemErrorText {
    public static func describe(_ error: Error) -> String {
        let nsError = error as NSError
        let code = "(\(nsError.domain) \(nsError.code))"

        switch (nsError.domain, nsError.code) {
        case (NSCocoaErrorDomain, NSFileWriteNoPermissionError),
             (NSCocoaErrorDomain, NSFileReadNoPermissionError),
             (NSPOSIXErrorDomain, Int(EPERM)),
             (NSPOSIXErrorDomain, Int(EACCES)):
            return L10n.text("Brak uprawnień \(code).", en: "Permission denied \(code).")
        case (NSCocoaErrorDomain, NSFileNoSuchFileError),
             (NSCocoaErrorDomain, NSFileReadNoSuchFileError),
             (NSPOSIXErrorDomain, Int(ENOENT)):
            return L10n.text("Plik nie istnieje \(code).", en: "The file no longer exists \(code).")
        case (NSCocoaErrorDomain, NSFileWriteVolumeReadOnlyError),
             (NSPOSIXErrorDomain, Int(EROFS)):
            return L10n.text("Dysk jest tylko do odczytu \(code).", en: "The volume is read-only \(code).")
        case (NSCocoaErrorDomain, NSFileWriteOutOfSpaceError),
             (NSPOSIXErrorDomain, Int(ENOSPC)):
            return L10n.text("Brak miejsca na dysku \(code).", en: "Not enough disk space \(code).")
        case (NSCocoaErrorDomain, NSUserCancelledError):
            return L10n.text("Anulowano.", en: "Cancelled.")
        default:
            if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? Error {
                return describe(underlying)
            }
            return L10n.text("Nieznany błąd systemu \(code).", en: "Unknown system error \(code).")
        }
    }
}
