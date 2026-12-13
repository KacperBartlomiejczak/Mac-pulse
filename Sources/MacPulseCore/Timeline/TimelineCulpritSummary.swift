import Foundation

public struct TimelineCulpritSummary: Identifiable, Sendable, Equatable {
    public var id: String { name }
    public let name: String
    public let peakCPUPercent: Double
    public let averageCPUPercent: Double
    public let peakMemoryBytes: UInt64
    public let occurrences: Int
    public let lastSeen: Date

    public init(
        name: String,
        peakCPUPercent: Double,
        averageCPUPercent: Double,
        peakMemoryBytes: UInt64,
        occurrences: Int,
        lastSeen: Date
    ) {
        self.name = name
        self.peakCPUPercent = peakCPUPercent
        self.averageCPUPercent = averageCPUPercent
        self.peakMemoryBytes = peakMemoryBytes
        self.occurrences = occurrences
        self.lastSeen = lastSeen
    }
}
