import Foundation

public enum MenuBarMetricFormatter {
    public static func label(
        for kind: WidgetMetricKind,
        snapshot: SystemSnapshot?,
        format: MenuBarValueFormat = .percentage
    ) -> String {
        guard let snapshot else {
            return placeholder(for: kind, format: format)
        }

        switch kind {
        case .cpu:
            let percent = Int(snapshot.cpu.totalUsagePercent.rounded())
            return "\(percent)%"
        case .memory:
            switch format {
            case .percentage:
                let percent = Int(snapshot.memory.usagePercent.rounded())
                return "\(percent)%"
            case .capacity:
                return ByteFormatter.formatBytes(snapshot.memory.usedBytes)
            }
        case .disk:
            switch format {
            case .percentage:
                let percent = Int(snapshot.disk.usagePercent.rounded())
                return "\(percent)%"
            case .capacity:
                return ByteFormatter.formatBytes(snapshot.disk.usedBytes)
            }
        case .network:
            if snapshot.network.downloadBytesPerSecond == 0,
               snapshot.network.uploadBytesPerSecond > 0 {
                return "↑ \(ByteFormatter.formatRate(snapshot.network.uploadBytesPerSecond))"
            }
            return "↓ \(ByteFormatter.formatRate(snapshot.network.downloadBytesPerSecond))"
        }
    }

    public static func placeholder(
        for kind: WidgetMetricKind,
        format: MenuBarValueFormat = .percentage
    ) -> String {
        switch kind {
        case .cpu:
            return "--%"
        case .memory:
            return format == .capacity ? "-- GB" : "--%"
        case .disk:
            return format == .capacity ? "-- GB" : "--%"
        case .network:
            return "↓ 0 B/s"
        }
    }

    /// Reference worst-case string used to compute a stable, non-jittering fixed width in the Menu Bar.
    public static func sizingTemplate(
        for kind: WidgetMetricKind,
        format: MenuBarValueFormat = .percentage
    ) -> String {
        switch kind {
        case .cpu:
            return "100%"
        case .memory:
            return format == .capacity ? "99.9 GB" : "100%"
        case .disk:
            return format == .capacity ? "999 GB" : "100%"
        case .network:
            return "↓ 99.9 MB/s"
        }
    }
}
