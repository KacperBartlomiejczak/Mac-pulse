import Foundation

public enum ProcessFilterMode: String, CaseIterable, Identifiable, Sendable {
    case all
    case applications
    case heavy

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .all:
            return L10n.text("Wszystkie", en: "All")
        case .applications:
            return L10n.text("Aplikacje", en: "Applications")
        case .heavy:
            return L10n.text("Wysokie zużycie", en: "High Usage")
        }
    }
}
