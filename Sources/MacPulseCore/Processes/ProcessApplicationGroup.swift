import Foundation

public struct ProcessApplicationGroup: Identifiable, Sendable, Equatable {
    public var id: pid_t { mainProcess.pid }

    public let mainProcess: ProcessEntry
    public let subprocesses: [ProcessEntry]

    public init(mainProcess: ProcessEntry, subprocesses: [ProcessEntry] = []) {
        self.mainProcess = mainProcess
        self.subprocesses = subprocesses
    }

    public var totalProcessCount: Int {
        1 + subprocesses.count
    }

    public var hasSubprocesses: Bool {
        !subprocesses.isEmpty
    }

    public var totalCPUPercent: Double {
        subprocesses.reduce(mainProcess.cpuPercent) { $0 + $1.cpuPercent }
    }

    public var totalMemoryBytes: UInt64 {
        subprocesses.reduce(mainProcess.memoryBytes) { $0 &+ $1.memoryBytes }
    }

    public var totalDiskReadBytesPerSecond: Double {
        subprocesses.reduce(mainProcess.diskReadBytesPerSecond) { $0 + $1.diskReadBytesPerSecond }
    }

    public var totalDiskWriteBytesPerSecond: Double {
        subprocesses.reduce(mainProcess.diskWriteBytesPerSecond) { $0 + $1.diskWriteBytesPerSecond }
    }

    public var totalDiskBytesPerSecond: Double {
        totalDiskReadBytesPerSecond + totalDiskWriteBytesPerSecond
    }

    public var totalNetworkDownloadBytesPerSecond: Double {
        subprocesses.reduce(mainProcess.networkDownloadBytesPerSecond) { $0 + $1.networkDownloadBytesPerSecond }
    }

    public var totalNetworkUploadBytesPerSecond: Double {
        subprocesses.reduce(mainProcess.networkUploadBytesPerSecond) { $0 + $1.networkUploadBytesPerSecond }
    }

    public var totalNetworkBytesPerSecond: Double {
        totalNetworkDownloadBytesPerSecond + totalNetworkUploadBytesPerSecond
    }

    public var totalEnergyImpact: Double {
        subprocesses.reduce(mainProcess.energyImpact) { $0 + $1.energyImpact }
    }
}
