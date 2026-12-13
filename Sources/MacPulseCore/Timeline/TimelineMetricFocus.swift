import Foundation

public enum TimelineMetricFocus: String, CaseIterable, Identifiable, Sendable {
    case cpu
    case memory
    case battery

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .cpu:
            "CPU"
        case .memory:
            "RAM"
        case .battery:
            L10n.text("Bateria", en: "Battery")
        }
    }

    public var systemImage: String {
        switch self {
        case .cpu:
            "cpu"
        case .memory:
            "memorychip"
        case .battery:
            "battery.75percent"
        }
    }

    public var spikeThreshold: Double {
        switch self {
        case .cpu:
            75.0
        case .memory:
            85.0
        case .battery:
            20.0 // Watts discharging
        }
    }
}
