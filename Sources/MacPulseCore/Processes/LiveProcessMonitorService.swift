import AppKit
import Darwin
import Foundation

public actor LiveProcessMonitorService: ProcessMonitorProvider {
    private var previousSamples: [pid_t: ProcessResourceSample] = [:]
    private let timebaseNumer: UInt64
    private let timebaseDenom: UInt64
    private let enableNetworkSampling: Bool

    public init(enableNetworkSampling: Bool = true) {
        var info = mach_timebase_info_data_t()
        if mach_timebase_info(&info) == KERN_SUCCESS, info.denom > 0 {
            self.timebaseNumer = UInt64(info.numer)
            self.timebaseDenom = UInt64(info.denom)
        } else {
            self.timebaseNumer = 1
            self.timebaseDenom = 1
        }
        self.enableNetworkSampling = enableNetworkSampling
    }

    public func collectProcesses() async -> [ProcessEntry] {
        let now = Date()
        let appMetadata = await fetchRunningAppMetadata()
        let networkTotals = enableNetworkSampling ? await fetchPerProcessNetworkTotals() : [:]
        let pids = listAllPIDs()

        var entries: [ProcessEntry] = []
        entries.reserveCapacity(pids.count)
        var currentSamples: [pid_t: ProcessResourceSample] = [:]
        currentSamples.reserveCapacity(pids.count)

        for pid in pids where pid > 0 {
            let metadata = appMetadata[pid]
            let executablePath = readProcessPath(pid: pid) ?? metadata?.bundlePath
            let rawName = metadata?.localizedName
                ?? readProcessName(pid: pid)
                ?? executablePath.map { URL(fileURLWithPath: $0).lastPathComponent }

            guard let name = rawName, !name.isEmpty else { continue }

            let stats = readProcessStats(pid: pid)
            let parentPID = readParentPID(pid: pid)
            let net = networkTotals[pid]

            let sample = ProcessResourceSample(
                pid: pid,
                cpuTimeNanoseconds: stats.cpuTimeNanoseconds,
                diskReadBytes: stats.diskReadBytes,
                diskWriteBytes: stats.diskWriteBytes,
                networkInBytes: net?.bytesIn ?? 0,
                networkOutBytes: net?.bytesOut ?? 0,
                idleWakeups: stats.idleWakeups,
                timestamp: now
            )

            let delta = ProcessDeltaCalculator.calculate(
                previous: previousSamples[pid],
                current: sample
            )
            currentSamples[pid] = sample

            let isRegularApp = metadata?.isRegularApp ?? false
            let isApp = isRegularApp
                || (metadata?.bundleIdentifier != nil && (metadata?.bundlePath?.hasSuffix(".app") ?? false))
            let resolvedPath = metadata?.bundlePath ?? executablePath

            let entry = ProcessEntry(
                pid: pid,
                parentPID: parentPID,
                name: name,
                bundleIdentifier: metadata?.bundleIdentifier,
                executablePath: resolvedPath,
                appBundlePath: metadata?.bundlePath ?? ProcessEntry.extractAppBundlePath(from: executablePath),
                isApplication: isApp,
                isRegularApplication: isRegularApp,
                cpuPercent: delta.cpuPercent,
                memoryBytes: stats.memoryBytes,
                diskReadBytesPerSecond: delta.diskReadBytesPerSecond,
                diskWriteBytesPerSecond: delta.diskWriteBytesPerSecond,
                networkDownloadBytesPerSecond: delta.networkDownloadBytesPerSecond,
                networkUploadBytesPerSecond: delta.networkUploadBytesPerSecond,
                energyImpact: delta.energyImpact
            )
            entries.append(entry)
        }

        previousSamples = currentSamples
        return entries
    }

    public func terminateProcess(pid: pid_t, mode: ProcessTerminationMode) async -> Bool {
        // Safety guard: never terminate launchd/kernel or MacPulse itself.
        guard pid > 1, pid != getpid() else {
            return false
        }

        let appResult: Bool? = await MainActor.run {
            guard let app = NSRunningApplication(processIdentifier: pid) else {
                return nil
            }
            switch mode {
            case .graceful:
                return app.terminate()
            case .force:
                return app.forceTerminate()
            }
        }

        if let appResult, appResult {
            return true
        }

        let signal: Int32 = mode == .graceful ? SIGTERM : SIGKILL
        return Darwin.kill(pid, signal) == 0
    }

    // MARK: - Private Native Inspection

    private func listAllPIDs() -> [pid_t] {
        let estimatedCount = proc_listallpids(nil, 0)
        guard estimatedCount > 0 else { return [] }

        let capacity = Int(estimatedCount) + 64
        var pids = [pid_t](repeating: 0, count: capacity)
        let bufferSize = Int32(capacity * MemoryLayout<pid_t>.stride)
        let actualCount = proc_listallpids(&pids, bufferSize)
        guard actualCount > 0 else { return [] }

        return Array(pids.prefix(Int(actualCount)))
    }

    private func readProcessStats(pid: pid_t) -> (
        cpuTimeNanoseconds: UInt64,
        memoryBytes: UInt64,
        diskReadBytes: UInt64,
        diskWriteBytes: UInt64,
        idleWakeups: UInt64
    ) {
        var rusage = rusage_info_v4()
        let rusageStatus = withUnsafeMutableBytes(of: &rusage) { rawBuffer -> Int32 in
            guard let baseAddress = rawBuffer.baseAddress else { return -1 }
            let bound = baseAddress.assumingMemoryBound(to: rusage_info_t?.self)
            return proc_pid_rusage(pid, RUSAGE_INFO_V4, bound)
        }

        if rusageStatus == 0 {
            let totalTicks = rusage.ri_user_time &+ rusage.ri_system_time
            let cpuNs = ticksToNanoseconds(totalTicks)
            let wakeups = rusage.ri_pkg_idle_wkups &+ rusage.ri_interrupt_wkups
            return (
                cpuTimeNanoseconds: cpuNs,
                memoryBytes: rusage.ri_phys_footprint,
                diskReadBytes: rusage.ri_diskio_bytesread,
                diskWriteBytes: rusage.ri_diskio_byteswritten,
                idleWakeups: wakeups
            )
        }

        // Fallback to PROC_PIDTASKINFO for processes where rusage isn't available.
        var taskInfo = proc_taskinfo()
        let taskInfoSize = Int32(MemoryLayout<proc_taskinfo>.stride)
        let result = proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &taskInfo, taskInfoSize)
        if result == taskInfoSize {
            let totalTicks = taskInfo.pti_total_user &+ taskInfo.pti_total_system
            let cpuNs = ticksToNanoseconds(totalTicks)
            return (
                cpuTimeNanoseconds: cpuNs,
                memoryBytes: taskInfo.pti_resident_size,
                diskReadBytes: 0,
                diskWriteBytes: 0,
                idleWakeups: 0
            )
        }

        return (0, 0, 0, 0, 0)
    }

    private func ticksToNanoseconds(_ ticks: UInt64) -> UInt64 {
        let (high, low) = ticks.multipliedFullWidth(by: timebaseNumer)
        if high == 0 {
            return low / timebaseDenom
        }
        return (ticks / timebaseDenom) &* timebaseNumer
    }

    private func readParentPID(pid: pid_t) -> pid_t {
        var bsdInfo = proc_bsdinfo()
        let bsdInfoSize = Int32(MemoryLayout<proc_bsdinfo>.stride)
        let result = proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &bsdInfo, bsdInfoSize)
        guard result == bsdInfoSize else { return 0 }
        return pid_t(bsdInfo.pbi_ppid)
    }

    private func readProcessName(pid: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: 256)
        let length = proc_name(pid, &buffer, UInt32(buffer.count))
        guard length > 0 else { return nil }
        return decodeCString(buffer)
    }

    private func readProcessPath(pid: pid_t) -> String? {
        // PROC_PIDPATHINFO_MAXSIZE is 4 * MAXPATHLEN (4096)
        var buffer = [CChar](repeating: 0, count: 4096)
        let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        guard length > 0 else { return nil }
        return decodeCString(buffer)
    }

    private func decodeCString(_ buffer: [CChar]) -> String {
        let endIndex = buffer.firstIndex(of: 0) ?? buffer.endIndex
        let bytes = buffer[..<endIndex].map { UInt8(bitPattern: $0) }
        return String(decoding: bytes, as: UTF8.self)
    }

    private func fetchRunningAppMetadata() async -> [pid_t: RunningAppMetadata] {
        await MainActor.run {
            var map: [pid_t: RunningAppMetadata] = [:]
            for app in NSWorkspace.shared.runningApplications {
                let pid = app.processIdentifier
                guard pid > 0 else { continue }
                map[pid] = RunningAppMetadata(
                    localizedName: app.localizedName,
                    bundleIdentifier: app.bundleIdentifier,
                    bundlePath: app.bundleURL?.path,
                    isRegularApp: app.activationPolicy == .regular
                )
            }
            return map
        }
    }

    private func fetchPerProcessNetworkTotals() async -> [pid_t: ProcessNetworkTotals] {
        await Task.detached(priority: .utility) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/nettop")
            process.arguments = ["-P", "-L", "1", "-x", "-J", "bytes_in,bytes_out"]

            let stdoutPipe = Pipe()
            process.standardOutput = stdoutPipe
            process.standardError = Pipe()

            do {
                try process.run()
            } catch {
                return [:]
            }

            let data = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()

            guard process.terminationStatus == 0,
                  let output = String(data: data, encoding: .utf8) else {
                return [:]
            }
            return NettopOutputParser.parse(output)
        }.value
    }
}
