import Foundation

public enum MenuBarMetricFormatter {
    public static func label(for kind: WidgetMetricKind, snapshot: SystemSnapshot?) -> String {
        guard let snapshot else {
            return placeholder(for: kind)
        }

        switch kind {
        case .cpu:
            let percent = Int(snapshot.cpu.totalUsagePercent.rounded())
            return "CPU \(percent)%"
        case .memory:
            let percent = Int(snapshot.memory.usagePercent.rounded())
            return "RAM \(percent)%"
        case .disk:
            if snapshot.disk.totalThroughputBytesPerSecond >= 102_400 {
                return "SSD \(ByteFormatter.formatRate(snapshot.disk.totalThroughputBytesPerSecond))"
            }
            let percent = Int(snapshot.disk.usagePercent.rounded())
            return "SSD \(percent)%"
        case .network:
            return "↓ \(ByteFormatter.formatRate(snapshot.network.downloadBytesPerSecond))"
        }
    }

    public static func placeholder(for kind: WidgetMetricKind) -> String {
        switch kind {
        case .cpu:
            return "CPU --%"
        case .memory:
            return "RAM --%"
        case .disk:
            return "SSD --%"
        case .network:
            return "↓ 0 B/s"
        }
    }
}
