import Foundation

public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case polish = "pl"
    case english = "en"

    public static let defaultsKey = "MacPulse.appLanguage"

    public static var current: AppLanguage {
        guard let raw = UserDefaults.standard.string(forKey: defaultsKey),
              let language = AppLanguage(rawValue: raw) else {
            return .english
        }
        return language
    }

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .polish:
            return "Polski"
        case .english:
            return "English"
        }
    }

    public var description: String {
        switch self {
        case .polish:
            return "Interfejs aplikacji w języku polskim"
        case .english:
            return "Application interface in English"
        }
    }

    public var systemImage: String {
        switch self {
        case .polish:
            return "globe.europe.africa.fill"
        case .english:
            return "globe.americas.fill"
        }
    }
}
