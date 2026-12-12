import Foundation

public enum ByteFormatter {
    private static let binaryUnits = ["B", "KB", "MB", "GB", "TB"]

    public static func formatBytes(_ bytes: UInt64) -> String {
        formatByteValue(Double(bytes))
    }

    public static func formatRate(_ bytesPerSecond: Double) -> String {
        let clamped = max(bytesPerSecond, 0)
        return "\(formatByteValue(clamped))/s"
    }

    public static func formatPercent(_ value: Double, decimals: Int = 1) -> String {
        let clamped = min(max(value, 0), 100)
        return String(format: "%.\(decimals)f%%", clamped)
    }

    public static func formatUnclampedPercent(_ value: Double, decimals: Int = 1) -> String {
        let clamped = max(value, 0)
        return String(format: "%.\(decimals)f%%", clamped)
    }

    private static func formatByteValue(_ value: Double) -> String {
        let clamped = max(value, 0)
        var scaled = clamped
        var unitIndex = 0

        while scaled >= 1024 && unitIndex < binaryUnits.count - 1 {
            scaled /= 1024
            unitIndex += 1
        }

        if unitIndex == 0 {
            return "\(Int(scaled.rounded())) \(binaryUnits[unitIndex])"
        }

        let decimals = scaled >= 100 ? 0 : 1
        return String(format: "%.\(decimals)f %@", scaled, binaryUnits[unitIndex])
    }
}
