import Foundation

public enum L10n {
    public static func text(_ pl: String, en: String) -> String {
        AppLanguage.current == .english ? en : pl
    }
}
