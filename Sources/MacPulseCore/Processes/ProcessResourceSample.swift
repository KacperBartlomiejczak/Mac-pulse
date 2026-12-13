import Foundation

public struct ProcessResourceSample: Sendable, Equatable {
    public let pid: pid_t
    public let cpuTimeNanoseconds: UInt64
    public let diskReadBytes: UInt64
    public let diskWriteBytes: UInt64
    public let networkInBytes: UInt64
    public let networkOutBytes: UInt64
    public let idleWakeups: UInt64
    public let timestamp: Date

    public init(
        pid: pid_t,
        cpuTimeNanoseconds: UInt64,
        diskReadBytes: UInt64,
        diskWriteBytes: UInt64,
        networkInBytes: UInt64,
        networkOutBytes: UInt64,
        idleWakeups: UInt64 = 0,
        timestamp: Date
    ) {
        self.pid = pid
        self.cpuTimeNanoseconds = cpuTimeNanoseconds
        self.diskReadBytes = diskReadBytes
        self.diskWriteBytes = diskWriteBytes
        self.networkInBytes = networkInBytes
        self.networkOutBytes = networkOutBytes
        self.idleWakeups = idleWakeups
        self.timestamp = timestamp
    }
}
