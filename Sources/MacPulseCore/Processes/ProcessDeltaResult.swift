import Foundation

public struct ProcessDeltaResult: Sendable, Equatable {
    public let cpuPercent: Double
    public let diskReadBytesPerSecond: Double
    public let diskWriteBytesPerSecond: Double
    public let networkDownloadBytesPerSecond: Double
    public let networkUploadBytesPerSecond: Double

    public static let zero = ProcessDeltaResult(
        cpuPercent: 0,
        diskReadBytesPerSecond: 0,
        diskWriteBytesPerSecond: 0,
        networkDownloadBytesPerSecond: 0,
        networkUploadBytesPerSecond: 0
    )

    public init(
        cpuPercent: Double,
        diskReadBytesPerSecond: Double,
        diskWriteBytesPerSecond: Double,
        networkDownloadBytesPerSecond: Double,
        networkUploadBytesPerSecond: Double
    ) {
        self.cpuPercent = max(cpuPercent, 0)
        self.diskReadBytesPerSecond = max(diskReadBytesPerSecond, 0)
        self.diskWriteBytesPerSecond = max(diskWriteBytesPerSecond, 0)
        self.networkDownloadBytesPerSecond = max(networkDownloadBytesPerSecond, 0)
        self.networkUploadBytesPerSecond = max(networkUploadBytesPerSecond, 0)
    }
}
