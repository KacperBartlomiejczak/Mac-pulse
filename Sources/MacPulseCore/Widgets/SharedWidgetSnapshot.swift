import Foundation

public struct SharedWidgetSnapshot: Codable, Equatable, Sendable {
    public let timestamp: Date
    public let cpuTotalPercent: Double
    public let cpuUserPercent: Double
    public let cpuSystemPercent: Double
    public let cpuCoreCount: Int
    public let memoryUsedBytes: UInt64
    public let memoryTotalBytes: UInt64
    public let memoryActiveBytes: UInt64
    public let memoryWiredBytes: UInt64
    public let memoryCompressedBytes: UInt64
    public let diskUsedBytes: UInt64
    public let diskTotalBytes: UInt64
    public let diskFreeBytes: UInt64
    public let diskReadBytesPerSecond: Double
    public let diskWriteBytesPerSecond: Double
    public let networkDownloadBytesPerSecond: Double
    public let networkUploadBytesPerSecond: Double
    public let networkTotalReceivedBytes: UInt64
    public let networkTotalSentBytes: UInt64

    public init(from snapshot: SystemSnapshot) {
        self.timestamp = snapshot.timestamp
        self.cpuTotalPercent = snapshot.cpu.totalUsagePercent
        self.cpuUserPercent = snapshot.cpu.userPercent
        self.cpuSystemPercent = snapshot.cpu.systemPercent
        self.cpuCoreCount = snapshot.cpu.coreCount
        self.memoryUsedBytes = snapshot.memory.usedBytes
        self.memoryTotalBytes = snapshot.memory.totalBytes
        self.memoryActiveBytes = snapshot.memory.activeBytes
        self.memoryWiredBytes = snapshot.memory.wiredBytes
        self.memoryCompressedBytes = snapshot.memory.compressedBytes
        self.diskUsedBytes = snapshot.disk.usedBytes
        self.diskTotalBytes = snapshot.disk.totalBytes
        self.diskFreeBytes = snapshot.disk.freeBytes
        self.diskReadBytesPerSecond = snapshot.disk.readBytesPerSecond
        self.diskWriteBytesPerSecond = snapshot.disk.writeBytesPerSecond
        self.networkDownloadBytesPerSecond = snapshot.network.downloadBytesPerSecond
        self.networkUploadBytesPerSecond = snapshot.network.uploadBytesPerSecond
        self.networkTotalReceivedBytes = snapshot.network.totalReceivedBytes
        self.networkTotalSentBytes = snapshot.network.totalSentBytes
    }

    public var systemSnapshot: SystemSnapshot {
        SystemSnapshot(
            timestamp: timestamp,
            cpu: CPUMetrics(
                totalUsagePercent: cpuTotalPercent,
                userPercent: cpuUserPercent,
                systemPercent: cpuSystemPercent,
                idlePercent: max(0, 100 - cpuTotalPercent),
                coreCount: cpuCoreCount
            ),
            memory: MemoryMetrics(
                totalBytes: memoryTotalBytes,
                usedBytes: memoryUsedBytes,
                activeBytes: memoryActiveBytes,
                wiredBytes: memoryWiredBytes,
                compressedBytes: memoryCompressedBytes,
                freeBytes: memoryTotalBytes > memoryUsedBytes ? memoryTotalBytes - memoryUsedBytes : 0
            ),
            disk: DiskMetrics(
                totalBytes: diskTotalBytes,
                usedBytes: diskUsedBytes,
                freeBytes: diskFreeBytes,
                readBytesPerSecond: diskReadBytesPerSecond,
                writeBytesPerSecond: diskWriteBytesPerSecond
            ),
            network: NetworkMetrics(
                downloadBytesPerSecond: networkDownloadBytesPerSecond,
                uploadBytesPerSecond: networkUploadBytesPerSecond,
                totalReceivedBytes: networkTotalReceivedBytes,
                totalSentBytes: networkTotalSentBytes
            )
        )
    }
}
