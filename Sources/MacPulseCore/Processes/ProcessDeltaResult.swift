import Foundation

public struct ProcessDeltaResult: Sendable, Equatable {
    public let cpuPercent: Double
    public let diskReadBytesPerSecond: Double
    public let diskWriteBytesPerSecond: Double
    public let networkDownloadBytesPerSecond: Double
    public let networkUploadBytesPerSecond: Double
    public let wakeupsPerSecond: Double
    public let energyImpact: Double

    public static let zero = ProcessDeltaResult(
        cpuPercent: 0,
        diskReadBytesPerSecond: 0,
        diskWriteBytesPerSecond: 0,
        networkDownloadBytesPerSecond: 0,
        networkUploadBytesPerSecond: 0,
        wakeupsPerSecond: 0,
        energyImpact: 0
    )

    public init(
        cpuPercent: Double,
        diskReadBytesPerSecond: Double,
        diskWriteBytesPerSecond: Double,
        networkDownloadBytesPerSecond: Double,
        networkUploadBytesPerSecond: Double,
        wakeupsPerSecond: Double = 0,
        energyImpact: Double = 0
    ) {
        self.cpuPercent = max(cpuPercent, 0)
        self.diskReadBytesPerSecond = max(diskReadBytesPerSecond, 0)
        self.diskWriteBytesPerSecond = max(diskWriteBytesPerSecond, 0)
        self.networkDownloadBytesPerSecond = max(networkDownloadBytesPerSecond, 0)
        self.networkUploadBytesPerSecond = max(networkUploadBytesPerSecond, 0)
        self.wakeupsPerSecond = max(wakeupsPerSecond, 0)
        self.energyImpact = max(energyImpact, 0)
    }
}
