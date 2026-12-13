import Foundation

public enum ProcessDeltaCalculator {
    public static func calculate(
        previous: ProcessResourceSample?,
        current: ProcessResourceSample
    ) -> ProcessDeltaResult {
        guard let previous, previous.pid == current.pid else {
            return .zero
        }

        let elapsed = current.timestamp.timeIntervalSince(previous.timestamp)
        guard elapsed > 0.001 else {
            return .zero
        }

        let cpuDeltaNs = current.cpuTimeNanoseconds >= previous.cpuTimeNanoseconds
            ? current.cpuTimeNanoseconds - previous.cpuTimeNanoseconds
            : 0
        let cpuSeconds = Double(cpuDeltaNs) / 1_000_000_000.0
        let cpuPercent = (cpuSeconds / elapsed) * 100.0

        let diskReadDelta = current.diskReadBytes >= previous.diskReadBytes
            ? current.diskReadBytes - previous.diskReadBytes
            : 0
        let diskWriteDelta = current.diskWriteBytes >= previous.diskWriteBytes
            ? current.diskWriteBytes - previous.diskWriteBytes
            : 0

        let netInDelta = current.networkInBytes >= previous.networkInBytes
            ? current.networkInBytes - previous.networkInBytes
            : 0
        let netOutDelta = current.networkOutBytes >= previous.networkOutBytes
            ? current.networkOutBytes - previous.networkOutBytes
            : 0

        let wakeupsDelta = current.idleWakeups >= previous.idleWakeups
            ? current.idleWakeups - previous.idleWakeups
            : 0

        let diskReadRate = Double(diskReadDelta) / elapsed
        let diskWriteRate = Double(diskWriteDelta) / elapsed
        let netInRate = Double(netInDelta) / elapsed
        let netOutRate = Double(netOutDelta) / elapsed
        let wakeupsPerSecond = Double(wakeupsDelta) / elapsed

        let energyImpact = calculateEnergyImpact(
            cpuPercent: cpuPercent,
            wakeupsPerSecond: wakeupsPerSecond,
            diskBytesPerSecond: diskReadRate + diskWriteRate,
            networkBytesPerSecond: netInRate + netOutRate
        )

        return ProcessDeltaResult(
            cpuPercent: cpuPercent,
            diskReadBytesPerSecond: diskReadRate,
            diskWriteBytesPerSecond: diskWriteRate,
            networkDownloadBytesPerSecond: netInRate,
            networkUploadBytesPerSecond: netOutRate,
            wakeupsPerSecond: wakeupsPerSecond,
            energyImpact: energyImpact
        )
    }

    /// Composite per-process Energy Impact score modeled after macOS Activity Monitor
    /// (combining CPU load, package idle wakeups, storage I/O, and network activity).
    public static func calculateEnergyImpact(
        cpuPercent: Double,
        wakeupsPerSecond: Double,
        diskBytesPerSecond: Double,
        networkBytesPerSecond: Double
    ) -> Double {
        let clampedCPU = max(cpuPercent, 0)
        let clampedWakeups = max(wakeupsPerSecond, 0)
        let diskMBPerSecond = max(diskBytesPerSecond, 0) / 1_048_576.0
        let networkMBPerSecond = max(networkBytesPerSecond, 0) / 1_048_576.0

        return clampedCPU
            + (clampedWakeups * 0.05)
            + (diskMBPerSecond * 0.4)
            + (networkMBPerSecond * 0.3)
    }
}
