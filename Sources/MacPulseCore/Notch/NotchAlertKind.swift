import Foundation

public enum NotchAlertKind: String, Sendable, Equatable, Hashable, CaseIterable {
    case unresponsiveApp
    case lowBattery
    case highCPU
    case lowDiskSpace

    public var priority: Int {
        switch self {
        case .unresponsiveApp:
            4
        case .lowBattery:
            3
        case .highCPU:
            2
        case .lowDiskSpace:
            1
        }
    }

    public var systemImage: String {
        switch self {
        case .unresponsiveApp:
            "exclamationmark.triangle.fill"
        case .lowBattery:
            "battery.25percent"
        case .highCPU:
            "flame.fill"
        case .lowDiskSpace:
            "internaldrive.fill"
        }
    }

    public var severity: ResourceLoadLevel {
        switch self {
        case .unresponsiveApp, .lowBattery, .highCPU:
            .critical
        case .lowDiskSpace:
            .elevated
        }
    }

    public var title: String {
        switch self {
        case .unresponsiveApp:
            L10n.text("Aplikacja nie odpowiada", en: "App Not Responding")
        case .lowBattery:
            L10n.text("Niski poziom baterii", en: "Low Battery")
        case .highCPU:
            L10n.text("Wysokie obciążenie CPU", en: "High CPU Load")
        case .lowDiskSpace:
            L10n.text("Mało miejsca na dysku", en: "Low Disk Space")
        }
    }
}
