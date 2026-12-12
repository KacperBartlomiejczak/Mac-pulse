import Testing
@testable import MacPulseCore

@Suite("Metrics Models")
struct MetricsModelsTests {
    @Test("MemoryMetrics computes usage percentage and clamps used bytes to total")
    func memoryUsageCalculation() {
        let memory = MemoryMetrics(
            totalBytes: 16_000,
            usedBytes: 12_000,
            activeBytes: 6_000,
            wiredBytes: 4_000,
            compressedBytes: 2_000,
            freeBytes: 4_000
        )

        #expect(abs(memory.usagePercent - 75.0) < 0.01)
        #expect(memory.loadLevel == .elevated)

        let zeroTotal = MemoryMetrics.zero
        #expect(zeroTotal.usagePercent == 0)
    }

    @Test("DiskMetrics computes usage percent and total throughput")
    func diskMetricsCalculation() {
        let disk = DiskMetrics(
            totalBytes: 1_000,
            usedBytes: 850,
            freeBytes: 150,
            readBytesPerSecond: 120.5,
            writeBytesPerSecond: 79.5
        )

        #expect(abs(disk.usagePercent - 85.0) < 0.01)
        #expect(disk.loadLevel == .critical)
        #expect(abs(disk.totalThroughputBytesPerSecond - 200.0) < 0.01)
    }

    @Test("NetworkMetrics clamps negative throughput rates to zero")
    func networkMetricsClamping() {
        let net = NetworkMetrics(
            downloadBytesPerSecond: -100,
            uploadBytesPerSecond: 512,
            totalReceivedBytes: 10_000,
            totalSentBytes: 2_000
        )

        #expect(net.downloadBytesPerSecond == 0)
        #expect(net.uploadBytesPerSecond == 512)
        #expect(net.totalThroughputBytesPerSecond == 512)
    }
}
