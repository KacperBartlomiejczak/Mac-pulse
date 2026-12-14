import Foundation
import Testing
@testable import MacPulseCore

@Suite("SystemErrorText", .serialized)
struct SystemErrorTextTests {
    private func withLanguage(_ language: AppLanguage, _ body: () -> Void) {
        let defaults = UserDefaults.standard
        let previous = defaults.string(forKey: AppLanguage.defaultsKey)
        defaults.set(language.rawValue, forKey: AppLanguage.defaultsKey)
        defer { defaults.set(previous, forKey: AppLanguage.defaultsKey) }
        body()
    }

    @Test("Permission errors use the app language, not the macOS language")
    func permissionInAppLanguage() {
        let error = NSError(domain: NSCocoaErrorDomain, code: NSFileWriteNoPermissionError)
        withLanguage(.english) {
            #expect(SystemErrorText.describe(error) == "Permission denied (NSCocoaErrorDomain 513).")
        }
        withLanguage(.polish) {
            #expect(SystemErrorText.describe(error) == "Brak uprawnień (NSCocoaErrorDomain 513).")
        }
    }

    @Test("Unknown errors fall back to the nested error, then to a generic message")
    func fallbacks() {
        let nested = NSError(domain: "X", code: 1, userInfo: [
            NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC)),
        ])
        withLanguage(.english) {
            #expect(SystemErrorText.describe(nested) == "Not enough disk space (NSPOSIXErrorDomain 28).")
            #expect(SystemErrorText.describe(NSError(domain: "X", code: 7)) == "Unknown system error (X 7).")
        }
    }
}
