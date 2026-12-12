import Foundation
import Testing
@testable import MacPulseCore

private actor MockSystemMetricsProvider: SystemMetricsProvider {
    private var snapshots: [SystemSnapshot]
    private var index = 0

    init(snapshots: [SystemSnapshot]) {
        self.snapshots = snapshots
    }

    func collectSnapshot() async -> SystemSnapshot {
        guard !snapshots.isEmpty else {
            return SystemSnapshot(cpu: .zero, memory: .zero, disk: .zero, network: .zero)
        }
        let snapshot = snapshots[min(index, snapshots.count - 1)]
        index += 1
        return snapshot
    }
}

@Suite("DashboardViewModel")
@MainActor
struct DashboardViewModelTests {
    @Test("Collects snapshots and bounds history to maxHistoryCount")
    func boundsHistoryLength() async {
        let snapshots = (1...5).map(Self.makeSnapshot(step:))

        let provider = MockSystemMetricsProvider(snapshots: snapshots)
        let viewModel = DashboardViewModel(metricsProvider: provider, maxHistoryCount: 3)

        for _ in 0..<5 {
            await viewModel.refreshOnce()
        }

        #expect(viewModel.history.count == 3)
        #expect(viewModel.cpuHistory == [30, 40, 50])
        #expect(viewModel.memoryHistory == [30, 40, 50])
        #expect(viewModel.diskThroughputHistoryMB == [3, 4, 5])
        #expect(viewModel.networkThroughputHistoryMB == [6, 8, 10])
        #expect(viewModel.latestSnapshot?.cpu.totalUsagePercent == 50)
    }

    private static func makeSnapshot(step: Int) -> SystemSnapshot {
        let stepDouble = Double(step)
        let cpu = CPUMetrics(
            totalUsagePercent: stepDouble * 10,
            userPercent: stepDouble * 8,
            systemPercent: stepDouble * 2,
            idlePercent: 100 - stepDouble * 10,
            coreCount: 8
        )
        let memory = MemoryMetrics(
            totalBytes: 1000,
            usedBytes: UInt64(step * 100),
            activeBytes: 0,
            wiredBytes: 0,
            compressedBytes: 0,
            freeBytes: UInt64(1000 - step * 100)
        )
        let disk = DiskMetrics(
            totalBytes: 1000,
            usedBytes: 500,
            freeBytes: 500,
            readBytesPerSecond: stepDouble * 1_048_576,
            writeBytesPerSecond: 0
        )
        let network = NetworkMetrics(
            downloadBytesPerSecond: stepDouble * 2_097_152,
            uploadBytesPerSecond: 0,
            totalReceivedBytes: 0,
            totalSentBytes: 0
        )
        return SystemSnapshot(cpu: cpu, memory: memory, disk: disk, network: network)
    }

    @Test("Toggles monitoring state cleanly")
    func togglesMonitoringState() {
        let provider = MockSystemMetricsProvider(snapshots: [])
        let viewModel = DashboardViewModel(metricsProvider: provider, refreshInterval: .seconds(60))

        #expect(viewModel.isMonitoring == false)
        viewModel.startMonitoring()
        #expect(viewModel.isMonitoring == true)
        viewModel.stopMonitoring()
        #expect(viewModel.isMonitoring == false)
    }
}
