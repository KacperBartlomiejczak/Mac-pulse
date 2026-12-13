import Foundation

public enum GPUMetricsParser {
    public static func parse(
        statistics: [String: Any],
        deviceName: String,
        totalMemoryBytes: UInt64,
        fallbackAllocatedBytes: UInt64 = 0
    ) -> GPUMetrics {
        let utilization = doubleValue(statistics["Device Utilization %"])
            ?? doubleValue(statistics["Renderer Utilization %"])
            ?? doubleValue(statistics["Tiler Utilization %"])
            ?? 0

        let allocatedBytes = uint64Value(statistics["In use system memory"])
            ?? uint64Value(statistics["vramUsedBytes"])
            ?? uint64Value(statistics["Alloc system memory"])
            ?? fallbackAllocatedBytes

        return GPUMetrics(
            deviceName: deviceName.isEmpty ? "GPU" : deviceName,
            utilizationPercent: utilization,
            allocatedMemoryBytes: allocatedBytes,
            totalMemoryBytes: totalMemoryBytes
        )
    }

    private static func doubleValue(_ value: Any?) -> Double? {
        (value as? NSNumber)?.doubleValue
    }

    private static func uint64Value(_ value: Any?) -> UInt64? {
        (value as? NSNumber)?.uint64Value
    }
}
