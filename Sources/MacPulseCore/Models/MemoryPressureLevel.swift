import Foundation

public enum MemoryPressureLevel: String, Sendable, Equatable, CaseIterable {
    case normal
    case warning
    case critical

    /// Maps Darwin `kern.memorystatus_vm_pressure_level` (1 = normal, 2 = warn, 4 = critical).
    public init(kernelLevel: Int32) {
        switch kernelLevel {
        case 4...:
            self = .critical
        case 2..<4:
            self = .warning
        default:
            self = .normal
        }
    }

    public static func from(usagePercent: Double) -> MemoryPressureLevel {
        if usagePercent >= 85 {
            return .critical
        } else if usagePercent >= 65 {
            return .warning
        }
        return .normal
    }

    public var title: String {
        switch self {
        case .normal:
            return L10n.text("Normalna", en: "Normal")
        case .warning:
            return L10n.text("Podwyższona", en: "Warning")
        case .critical:
            return L10n.text("Krytyczna", en: "Critical")
        }
    }

    public var loadLevel: ResourceLoadLevel {
        switch self {
        case .normal:
            return .optimal
        case .warning:
            return .elevated
        case .critical:
            return .critical
        }
    }
}
