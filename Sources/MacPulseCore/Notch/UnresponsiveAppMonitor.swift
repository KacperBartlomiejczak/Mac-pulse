import AppKit
import Darwin
import Foundation

public protocol UnresponsiveAppProviding: Sendable {
    func detectUnresponsiveApps() async -> [String]
}

public struct LiveUnresponsiveAppMonitor: UnresponsiveAppProviding {
    public init() {}

    public func detectUnresponsiveApps() async -> [String] {
        let regularApps: [(pid: pid_t, name: String)] = await MainActor.run {
            let currentPID = getpid()
            return NSWorkspace.shared.runningApplications.compactMap { app in
                guard app.activationPolicy == .regular,
                      app.processIdentifier > 1,
                      app.processIdentifier != currentPID,
                      !app.isTerminated,
                      let name = app.localizedName,
                      !name.isEmpty else {
                    return nil
                }
                return (pid: app.processIdentifier, name: name)
            }
        }

        var unresponsive: [String] = []
        for app in regularApps {
            if isProcessStoppedOrZombie(pid: app.pid) {
                unresponsive.append(app.name)
            }
        }
        return unresponsive
    }

    private func isProcessStoppedOrZombie(pid: pid_t) -> Bool {
        var bsdInfo = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.stride)
        let result = proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &bsdInfo, size)
        guard result == size else { return false }

        let status = Int32(bsdInfo.pbi_status)
        return status == SSTOP || status == SZOMB
    }
}
