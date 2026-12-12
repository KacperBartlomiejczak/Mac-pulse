import Foundation

public struct ProcessEntry: Identifiable, Sendable, Equatable {
    public var id: pid_t { pid }

    public let pid: pid_t
    public let name: String
    public let bundleIdentifier: String?
    public let executablePath: String?
    public let isApplication: Bool
    public let cpuPercent: Double
    public let memoryBytes: UInt64
    public let diskReadBytesPerSecond: Double
    public let diskWriteBytesPerSecond: Double
    public let networkDownloadBytesPerSecond: Double
    public let networkUploadBytesPerSecond: Double

    public init(
        pid: pid_t,
        name: String,
        bundleIdentifier: String? = nil,
        executablePath: String? = nil,
        isApplication: Bool = false,
        cpuPercent: Double = 0,
        memoryBytes: UInt64 = 0,
        diskReadBytesPerSecond: Double = 0,
        diskWriteBytesPerSecond: Double = 0,
        networkDownloadBytesPerSecond: Double = 0,
        networkUploadBytesPerSecond: Double = 0
    ) {
        self.pid = pid
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.executablePath = executablePath
        self.isApplication = isApplication
        self.cpuPercent = max(cpuPercent, 0)
        self.memoryBytes = memoryBytes
        self.diskReadBytesPerSecond = max(diskReadBytesPerSecond, 0)
        self.diskWriteBytesPerSecond = max(diskWriteBytesPerSecond, 0)
        self.networkDownloadBytesPerSecond = max(networkDownloadBytesPerSecond, 0)
        self.networkUploadBytesPerSecond = max(networkUploadBytesPerSecond, 0)
    }

    public var totalDiskBytesPerSecond: Double {
        diskReadBytesPerSecond + diskWriteBytesPerSecond
    }

    public var totalNetworkBytesPerSecond: Double {
        networkDownloadBytesPerSecond + networkUploadBytesPerSecond
    }

    public var cpuLoadLevel: ResourceLoadLevel {
        ResourceLoadLevel.from(percentage: cpuPercent)
    }
}
