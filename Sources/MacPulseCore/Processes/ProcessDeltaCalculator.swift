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

        return ProcessDeltaResult(
            cpuPercent: cpuPercent,
            diskReadBytesPerSecond: Double(diskReadDelta) / elapsed,
            diskWriteBytesPerSecond: Double(diskWriteDelta) / elapsed,
            networkDownloadBytesPerSecond: Double(netInDelta) / elapsed,
            networkUploadBytesPerSecond: Double(netOutDelta) / elapsed
        )
    }
}
