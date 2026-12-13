import Foundation

public struct TimelineSample: Identifiable, Sendable, Equatable, Codable {
    public let id: UUID
    public let timestamp: Date
    public let cpuPercent: Double
    public let memoryPercent: Double
    public let memoryUsedBytes: UInt64
    public let batteryPercent: Double?
    public let batteryDischargeWatts: Double?
    public let topCPUProcesses: [TimelineProcessAttribution]
    public let topMemoryProcesses: [TimelineProcessAttribution]

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        cpuPercent: Double,
        memoryPercent: Double,
        memoryUsedBytes: UInt64,
        batteryPercent: Double? = nil,
        batteryDischargeWatts: Double? = nil,
        topCPUProcesses: [TimelineProcessAttribution] = [],
        topMemoryProcesses: [TimelineProcessAttribution] = []
    ) {
        self.id = id
        self.timestamp = timestamp
        self.cpuPercent = min(max(cpuPercent, 0), 100)
        self.memoryPercent = min(max(memoryPercent, 0), 100)
        self.memoryUsedBytes = memoryUsedBytes
        self.batteryPercent = batteryPercent.map { min(max($0, 0), 100) }
        self.batteryDischargeWatts = batteryDischargeWatts.map { max($0, 0) }
        self.topCPUProcesses = topCPUProcesses
        self.topMemoryProcesses = topMemoryProcesses
    }

    public func value(for focus: TimelineMetricFocus) -> Double {
        switch focus {
        case .cpu:
            cpuPercent
        case .memory:
            memoryPercent
        case .battery:
            batteryDischargeWatts ?? (batteryPercent ?? 0)
        }
    }

    public func topProcesses(for focus: TimelineMetricFocus) -> [TimelineProcessAttribution] {
        switch focus {
        case .cpu, .battery:
            topCPUProcesses
        case .memory:
            topMemoryProcesses
        }
    }
}
