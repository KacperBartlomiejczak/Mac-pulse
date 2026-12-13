import Foundation

public enum NetworkUsagePeriod: String, CaseIterable, Identifiable, Sendable {
    case today
    case thisMonth

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .today:
            return L10n.text("Dziś", en: "Today")
        case .thisMonth:
            return L10n.text("Ten miesiąc", en: "This Month")
        }
    }
}
