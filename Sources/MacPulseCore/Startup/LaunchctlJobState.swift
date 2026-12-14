import Foundation

public struct LaunchctlJobState: Equatable, Sendable {
    public let pid: Int32?
    public let lastExitStatus: Int
    public let label: String

    public init(pid: Int32?, lastExitStatus: Int, label: String) {
        self.pid = pid
        self.lastExitStatus = lastExitStatus
        self.label = label
    }
}
