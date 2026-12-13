import Foundation

public struct GPUMetrics: Sendable, Equatable {
    public let deviceName: String
    public let utilizationPercent: Double
    public let allocatedMemoryBytes: UInt64
    public let totalMemoryBytes: UInt64

    public init(
        deviceName: String,
        utilizationPercent: Double,
        allocatedMemoryBytes: UInt64,
        totalMemoryBytes: UInt64
    ) {
        self.deviceName = deviceName
        self.utilizationPercent = min(max(utilizationPercent, 0), 100)
        self.allocatedMemoryBytes = allocatedMemoryBytes
        self.totalMemoryBytes = totalMemoryBytes
    }

    public var memoryUsagePercent: Double {
        guard totalMemoryBytes > 0 else { return 0 }
        return min(Double(allocatedMemoryBytes) / Double(totalMemoryBytes) * 100.0, 100.0)
    }

    public var loadLevel: ResourceLoadLevel {
        ResourceLoadLevel.from(percentage: utilizationPercent)
    }

    public static let zero = GPUMetrics(
        deviceName: "GPU",
        utilizationPercent: 0,
        allocatedMemoryBytes: 0,
        totalMemoryBytes: 0
    )
}
