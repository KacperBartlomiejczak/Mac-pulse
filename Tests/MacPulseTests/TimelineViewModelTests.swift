import Foundation
import MacPulseCore
import Testing

private struct MockTimelineMetricsProvider: SystemMetricsProvider {
    let snapshot: SystemSnapshot

    func collectSnapshot() async -> SystemSnapshot {
        snapshot
    }
}

private struct MockTimelineProcessProvider: ProcessMonitorProvider {
    let entries: [ProcessEntry]

    func collectProcesses() async -> [ProcessEntry] {
        entries
    }

    func terminateProcess(pid: pid_t, mode: ProcessTerminationMode) async -> Bool {
        false
    }
}

@Suite("TimelineViewModel recording & inspection")
@MainActor
struct TimelineViewModelTests {
    @Test("Records snapshot with top CPU and memory attribution and supports spike jump & clear")
    func recordsAndInspectsSamples() async throws {
        let gib: UInt64 = 1_073_741_824
        let t0 = Date(timeIntervalSince1970: 600_000)
        let snapshot = SystemSnapshot(
            timestamp: t0,
            cpu: CPUMetrics(totalUsagePercent: 86, userPercent: 70, systemPercent: 16, idlePercent: 14, coreCount: 10),
            memory: MemoryMetrics(
                totalBytes: 16 * gib,
                usedBytes: 12 * gib,
                activeBytes: 8 * gib,
                wiredBytes: 2 * gib,
                compressedBytes: 2 * gib,
                freeBytes: 4 * gib
            ),
            disk: DiskMetrics(totalBytes: 500 * gib, usedBytes: 200 * gib, freeBytes: 300 * gib, readBytesPerSecond: 0, writeBytesPerSecond: 0),
            network: .zero,
            battery: BatteryMetrics(isPresent: true, chargePercent: 64, isCharging: false, isPluggedIn: false, powerWatts: -24.5)
        )

        let processes = [
            ProcessEntry(
                pid: 42,
                name: "Xcode",
                isApplication: true,
                cpuPercent: 82.0,
                memoryBytes: 3 * gib,
                diskReadBytesPerSecond: 0,
                diskWriteBytesPerSecond: 0,
                networkDownloadBytesPerSecond: 0,
                networkUploadBytesPerSecond: 0
            ),
            ProcessEntry(
                pid: 99,
                name: "Google Chrome",
                isApplication: true,
                cpuPercent: 14.0,
                memoryBytes: 6 * gib,
                diskReadBytesPerSecond: 0,
                diskWriteBytesPerSecond: 0,
                networkDownloadBytesPerSecond: 0,
                networkUploadBytesPerSecond: 0
            )
        ]

        let viewModel = TimelineViewModel(
            metricsProvider: MockTimelineMetricsProvider(snapshot: snapshot),
            processProvider: MockTimelineProcessProvider(entries: processes),
            store: nil,
            samplingInterval: .seconds(60)
        )

        await viewModel.recordSampleNow()

        #expect(viewModel.displayedSamples.count == 1)
        #expect(viewModel.inspectedSample?.topCPUProcesses.first?.name == "Xcode")
        #expect(viewModel.inspectedSample?.topMemoryProcesses.first?.name == "Google Chrome")
        #expect(viewModel.inspectedSample?.batteryDischargeWatts == 24.5)
        #expect(viewModel.spikeEvents.count == 1)

        let spike = try #require(viewModel.spikeEvents.first)
        viewModel.selectSpike(spike)
        #expect(viewModel.selectedSample?.id == spike.sampleID)

        viewModel.clearHistory()
        #expect(viewModel.displayedSamples.isEmpty)
        #expect(viewModel.selectedSample == nil)
    }
}
