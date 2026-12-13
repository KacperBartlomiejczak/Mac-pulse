import Foundation

public enum TimelineTimeRange: String, CaseIterable, Identifiable, Sendable {
    case oneHour
    case twentyFourHours

    public var id: String { rawValue }

    public var durationSeconds: TimeInterval {
        switch self {
        case .oneHour:
            3_600
        case .twentyFourHours:
            86_400
        }
    }

    public var shortTitle: String {
        switch self {
        case .oneHour:
            "1h"
        case .twentyFourHours:
            "24h"
        }
    }

    public var title: String {
        switch self {
        case .oneHour:
            L10n.text("Ostatnia 1 godz.", en: "Last 1 Hour")
        case .twentyFourHours:
            L10n.text("Ostatnie 24 godz.", en: "Last 24 Hours")
        }
    }
}
