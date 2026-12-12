import SwiftUI

public enum ResourceLoadLevel: String, Sendable, Equatable {
    case optimal
    case elevated
    case critical

    public static func from(percentage: Double) -> ResourceLoadLevel {
        switch percentage {
        case ..<50:
            return .optimal
        case 50..<80:
            return .elevated
        default:
            return .critical
        }
    }

    public var label: String {
        switch self {
        case .optimal:
            return "Optymalne"
        case .elevated:
            return "Podwyższone"
        case .critical:
            return "Krytyczne"
        }
    }

    public var color: Color {
        switch self {
        case .optimal:
            return ThemeColors.statusOptimal
        case .elevated:
            return ThemeColors.statusElevated
        case .critical:
            return ThemeColors.statusCritical
        }
    }
}
