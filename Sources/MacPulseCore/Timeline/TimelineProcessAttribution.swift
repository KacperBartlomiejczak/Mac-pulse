import Foundation

public struct TimelineProcessAttribution: Identifiable, Sendable, Equatable, Codable {
    public var id: String { "\(pid)-\(name)" }
    public let pid: pid_t
    public let name: String
    public let bundleIdentifier: String?
    public let cpuPercent: Double
    public let memoryBytes: UInt64
    public let isApplication: Bool

    public init(
        pid: pid_t,
        name: String,
        bundleIdentifier: String? = nil,
        cpuPercent: Double,
        memoryBytes: UInt64,
        isApplication: Bool = false
    ) {
        self.pid = pid
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.cpuPercent = max(0, cpuPercent)
        self.memoryBytes = memoryBytes
        self.isApplication = isApplication
    }
}
