import Foundation

public struct NotchAlertThresholds: Sendable, Equatable {
    public let cpuPercent: Double
    public let cpuSustainedSeconds: TimeInterval
    public let lowDiskFreeBytes: UInt64
    public let lowDiskUsagePercent: Double
    public let lowBatteryPercent: Double
    public let dismissCooldownSeconds: TimeInterval

    public init(
        cpuPercent: Double = 90.0,
        cpuSustainedSeconds: TimeInterval = 15.0,
        lowDiskFreeBytes: UInt64 = 10 * 1_073_741_824, // 10 GiB
        lowDiskUsagePercent: Double = 92.0,
        lowBatteryPercent: Double = 15.0,
        dismissCooldownSeconds: TimeInterval = 300.0
    ) {
        self.cpuPercent = cpuPercent
        self.cpuSustainedSeconds = cpuSustainedSeconds
        self.lowDiskFreeBytes = lowDiskFreeBytes
        self.lowDiskUsagePercent = lowDiskUsagePercent
        self.lowBatteryPercent = lowBatteryPercent
        self.dismissCooldownSeconds = dismissCooldownSeconds
    }

    public static let `default` = NotchAlertThresholds()
}
