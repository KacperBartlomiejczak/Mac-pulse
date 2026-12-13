import Foundation

public enum ThermalSensorCategory: String, CaseIterable, Identifiable, Sendable, Equatable {
    case cpu
    case gpu
    case battery
    case storage
    case system

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .cpu:
            return "CPU"
        case .gpu:
            return "GPU"
        case .battery:
            return L10n.text("Bateria", en: "Battery")
        case .storage:
            return "SSD"
        case .system:
            return L10n.text("System", en: "System")
        }
    }

    public var systemImage: String {
        switch self {
        case .cpu:
            return "cpu"
        case .gpu:
            return "display"
        case .battery:
            return "battery.75percent"
        case .storage:
            return "internaldrive"
        case .system:
            return "thermometer.medium"
        }
    }
}
