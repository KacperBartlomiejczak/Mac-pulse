import Foundation

public struct NetworkMetrics: Sendable, Equatable {
    public let downloadBytesPerSecond: Double
    public let uploadBytesPerSecond: Double
    public let totalReceivedBytes: UInt64
    public let totalSentBytes: UInt64

    public init(
        downloadBytesPerSecond: Double,
        uploadBytesPerSecond: Double,
        totalReceivedBytes: UInt64,
        totalSentBytes: UInt64
    ) {
        self.downloadBytesPerSecond = max(downloadBytesPerSecond, 0)
        self.uploadBytesPerSecond = max(uploadBytesPerSecond, 0)
        self.totalReceivedBytes = totalReceivedBytes
        self.totalSentBytes = totalSentBytes
    }

    public var totalThroughputBytesPerSecond: Double {
        downloadBytesPerSecond + uploadBytesPerSecond
    }

    public static let zero = NetworkMetrics(
        downloadBytesPerSecond: 0,
        uploadBytesPerSecond: 0,
        totalReceivedBytes: 0,
        totalSentBytes: 0
    )
}
