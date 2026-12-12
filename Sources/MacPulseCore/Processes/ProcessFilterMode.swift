import Foundation

public enum ProcessFilterMode: String, CaseIterable, Identifiable, Sendable {
    case all
    case applications
    case heavy

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .all:
            return "Wszystkie"
        case .applications:
            return "Aplikacje"
        case .heavy:
            return "Wysokie zużycie"
        }
    }
}
