import Foundation

public protocol ProcessMonitorProvider: Sendable {
    func collectProcesses() async -> [ProcessEntry]
    func terminateProcess(pid: pid_t, mode: ProcessTerminationMode) async -> Bool
}
