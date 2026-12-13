import Foundation

public struct TimelineSpikeEvent: Identifiable, Sendable, Equatable {
    public var id: UUID { sampleID }
    public let sampleID: UUID
    public let timestamp: Date
    public let focus: TimelineMetricFocus
    public let peakValue: Double
    public let culpritName: String?
    public let culpritValue: String?

    public init(
        sampleID: UUID,
        timestamp: Date,
        focus: TimelineMetricFocus,
        peakValue: Double,
        culpritName: String?,
        culpritValue: String?
    ) {
        self.sampleID = sampleID
        self.timestamp = timestamp
        self.focus = focus
        self.peakValue = peakValue
        self.culpritName = culpritName
        self.culpritValue = culpritValue
    }
}
