import Foundation
import MacPulseCore
import Testing

@Suite("SharedWidgetSnapshotStore Tests")
struct SharedWidgetSnapshotStoreTests {
    @Test("Saves and loads a fresh SystemSnapshot round-trip via JSON")
    func savesAndLoadsSnapshot() throws {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("macpulse-widget-test-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = SharedWidgetSnapshotStore(storageURL: tempURL)
        let original = SystemSnapshot(
            timestamp: Date(),
            cpu: CPUMetrics(totalUsagePercent: 42.5, userPercent: 30.0, systemPercent: 12.5, idlePercent: 57.5, coreCount: 10),
            memory: MemoryMetrics(totalBytes: 16_000_000_000, usedBytes: 8_000_000_000, activeBytes: 4_000_000_000, wiredBytes: 2_000_000_000, compressedBytes: 2_000_000_000, freeBytes: 8_000_000_000),
            disk: DiskMetrics(totalBytes: 500_000_000_000, usedBytes: 200_000_000_000, freeBytes: 300_000_000_000, readBytesPerSecond: 5_000_000, writeBytesPerSecond: 1_000_000),
            network: NetworkMetrics(downloadBytesPerSecond: 1_200_000, uploadBytesPerSecond: 300_000, totalReceivedBytes: 9_000_000, totalSentBytes: 1_000_000)
        )

        store.save(original)
        let loaded = try #require(store.load(maxAge: 60))

        #expect(loaded.cpu.totalUsagePercent == original.cpu.totalUsagePercent)
        #expect(loaded.cpu.coreCount == original.cpu.coreCount)
        #expect(loaded.memory.usedBytes == original.memory.usedBytes)
        #expect(loaded.disk.freeBytes == original.disk.freeBytes)
        #expect(loaded.network.downloadBytesPerSecond == original.network.downloadBytesPerSecond)
    }

    @Test("Returns nil when cached snapshot is older than maxAge")
    func expiresStaleSnapshot() {
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("macpulse-widget-stale-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let store = SharedWidgetSnapshotStore(storageURL: tempURL)
        let stale = SystemSnapshot(
            timestamp: Date().addingTimeInterval(-120),
            cpu: .zero,
            memory: .zero,
            disk: .zero,
            network: .zero
        )

        store.save(stale)
        #expect(store.load(maxAge: 30) == nil)
    }
}
