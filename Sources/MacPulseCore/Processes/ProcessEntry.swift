import Foundation

public struct ProcessEntry: Identifiable, Sendable, Equatable {
    public var id: pid_t { pid }

    public let pid: pid_t
    public let parentPID: pid_t
    public let name: String
    public let bundleIdentifier: String?
    public let executablePath: String?
    public let appBundlePath: String?
    public let isApplication: Bool
    public let isRegularApplication: Bool
    public let cpuPercent: Double
    public let memoryBytes: UInt64
    public let diskReadBytesPerSecond: Double
    public let diskWriteBytesPerSecond: Double
    public let networkDownloadBytesPerSecond: Double
    public let networkUploadBytesPerSecond: Double
    public let energyImpact: Double

    public init(
        pid: pid_t,
        parentPID: pid_t = 0,
        name: String,
        bundleIdentifier: String? = nil,
        executablePath: String? = nil,
        appBundlePath: String? = nil,
        isApplication: Bool = false,
        isRegularApplication: Bool? = nil,
        cpuPercent: Double = 0,
        memoryBytes: UInt64 = 0,
        diskReadBytesPerSecond: Double = 0,
        diskWriteBytesPerSecond: Double = 0,
        networkDownloadBytesPerSecond: Double = 0,
        networkUploadBytesPerSecond: Double = 0,
        energyImpact: Double = 0
    ) {
        self.pid = pid
        self.parentPID = parentPID
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.executablePath = executablePath
        self.appBundlePath = appBundlePath ?? Self.extractAppBundlePath(from: executablePath)
        self.isApplication = isApplication
        self.isRegularApplication = isRegularApplication ?? isApplication
        self.cpuPercent = max(cpuPercent, 0)
        self.memoryBytes = memoryBytes
        self.diskReadBytesPerSecond = max(diskReadBytesPerSecond, 0)
        self.diskWriteBytesPerSecond = max(diskWriteBytesPerSecond, 0)
        self.networkDownloadBytesPerSecond = max(networkDownloadBytesPerSecond, 0)
        self.networkUploadBytesPerSecond = max(networkUploadBytesPerSecond, 0)
        self.energyImpact = max(energyImpact, 0)
    }

    public static func extractAppBundlePath(from path: String?) -> String? {
        guard let path, !path.isEmpty else { return nil }
        if path.hasSuffix(".app") {
            return path
        }
        guard let range = path.range(of: ".app/") else {
            return nil
        }
        return String(path[..<range.upperBound].dropLast())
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
