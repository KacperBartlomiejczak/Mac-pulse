import Foundation

public struct MemoryMetrics: Sendable, Equatable {
    public let totalBytes: UInt64
    public let usedBytes: UInt64
    public let activeBytes: UInt64
    public let wiredBytes: UInt64
    public let compressedBytes: UInt64
    public let freeBytes: UInt64
    public let pressureLevel: MemoryPressureLevel

    public init(
        totalBytes: UInt64,
        usedBytes: UInt64,
        activeBytes: UInt64,
        wiredBytes: UInt64,
        compressedBytes: UInt64,
        freeBytes: UInt64,
        pressureLevel: MemoryPressureLevel? = nil
    ) {
        self.totalBytes = totalBytes
        let clampedUsed = min(usedBytes, totalBytes)
        self.usedBytes = clampedUsed
        self.activeBytes = activeBytes
        self.wiredBytes = wiredBytes
        self.compressedBytes = compressedBytes
        self.freeBytes = freeBytes

        if let pressureLevel {
            self.pressureLevel = pressureLevel
        } else {
            let usage = totalBytes > 0 ? (Double(clampedUsed) / Double(totalBytes)) * 100.0 : 0
            self.pressureLevel = MemoryPressureLevel.from(usagePercent: usage)
        }
    }

    public var usagePercent: Double {
        guard totalBytes > 0 else { return 0 }
        return min(max((Double(usedBytes) / Double(totalBytes)) * 100.0, 0), 100)
    }

    public var loadLevel: ResourceLoadLevel {
        ResourceLoadLevel.from(percentage: usagePercent)
    }

    public static let zero = MemoryMetrics(
        totalBytes: 0,
        usedBytes: 0,
        activeBytes: 0,
        wiredBytes: 0,
        compressedBytes: 0,
        freeBytes: 0
    )
}
