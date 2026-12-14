import Foundation

/// Po jakim czasie bez otwarcia plik uznajemy za „stary i nieużywany”.
public enum StaleFileAge: Int, CaseIterable, Identifiable, Sendable {
    case threeMonths = 3
    case sixMonths = 6
    case twelveMonths = 12

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .threeMonths: return L10n.text("3 mies.", en: "3 months")
        case .sixMonths: return L10n.text("6 mies.", en: "6 months")
        case .twelveMonths: return L10n.text("12 mies.", en: "12 months")
        }
    }

    public func cutoffDate(from now: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .month, value: -rawValue, to: now) ?? now
    }
}
