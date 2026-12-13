import Foundation

public enum NetworkViewTab: String, CaseIterable, Identifiable, Sendable {
    case liveConnections
    case usageStats

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .liveConnections:
            return L10n.text("Połączenia na żywo", en: "Live Connections")
        case .usageStats:
            return L10n.text("Statystyki transferu", en: "Data Usage")
        }
    }
}
