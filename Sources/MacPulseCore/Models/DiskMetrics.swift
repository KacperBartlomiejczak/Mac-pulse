import Foundation

public struct DiskMetrics: Sendable, Equatable {
    public let totalBytes: UInt64
    public let usedBytes: UInt64
    public let freeBytes: UInt64
    public let readBytesPerSecond: Double
    public let writeBytesPerSecond: Double

    public init(
        totalBytes: UInt64,
        usedBytes: UInt64,
        freeBytes: UInt64,
        readBytesPerSecond: Double,
        writeBytesPerSecond: Double
    ) {
        self.totalBytes = totalBytes
        self.usedBytes = min(usedBytes, totalBytes)
        self.freeBytes = freeBytes
        self.readBytesPerSecond = max(readBytesPerSecond, 0)
        self.writeBytesPerSecond = max(writeBytesPerSecond, 0)
    }

    public var usagePercent: Double {
        guard totalBytes > 0 else { return 0 }
        return min(max((Double(usedBytes) / Double(totalBytes)) * 100.0, 0), 100)
    }

    public var totalThroughputBytesPerSecond: Double {
        readBytesPerSecond + writeBytesPerSecond
    }

    public var loadLevel: ResourceLoadLevel {
        ResourceLoadLevel.from(percentage: usagePercent)
    }

    public static let zero = DiskMetrics(
        totalBytes: 0,
        usedBytes: 0,
        freeBytes: 0,
        readBytesPerSecond: 0,
        writeBytesPerSecond: 0
    )
}
