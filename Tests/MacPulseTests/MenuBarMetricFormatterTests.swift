import Foundation
import MacPulseCore
import Testing

@Suite("MenuBarMetricFormatter Tests")
struct MenuBarMetricFormatterTests {
    @Test("Returns readable placeholders when snapshot is nil", arguments: WidgetMetricKind.allCases)
    func placeholdersWhenNil(kind: WidgetMetricKind) {
        let text = MenuBarMetricFormatter.label(for: kind, snapshot: nil)
        #expect(text == MenuBarMetricFormatter.placeholder(for: kind))
        #expect(!text.isEmpty)
    }

    @Test("Formats CPU, RAM, idle Disk, and Network labels cleanly")
    func formatsLiveSnapshot() {
        let snapshot = SystemSnapshot(
            cpu: CPUMetrics(
                totalUsagePercent: 27.6,
                userPercent: 20.0,
                systemPercent: 7.6,
                idlePercent: 72.4,
                coreCount: 10
            ),
            memory: MemoryMetrics(
                totalBytes: 16 * 1_073_741_824,
                usedBytes: 10 * 1_073_741_824,
                activeBytes: 6 * 1_073_741_824,
                wiredBytes: 2 * 1_073_741_824,
                compressedBytes: 2 * 1_073_741_824,
                freeBytes: 6 * 1_073_741_824
            ),
            disk: DiskMetrics(
                totalBytes: 1_000_000_000_000,
                usedBytes: 640_000_000_000,
                freeBytes: 360_000_000_000,
                readBytesPerSecond: 1024,
                writeBytesPerSecond: 2048
            ),
            network: NetworkMetrics(
                downloadBytesPerSecond: 2_097_152,
                uploadBytesPerSecond: 524_288,
                totalReceivedBytes: 100_000_000,
                totalSentBytes: 20_000_000
            )
        )

        #expect(MenuBarMetricFormatter.label(for: .cpu, snapshot: snapshot) == "CPU 28%")
        #expect(MenuBarMetricFormatter.label(for: .memory, snapshot: snapshot) == "RAM 63%")
        #expect(MenuBarMetricFormatter.label(for: .disk, snapshot: snapshot) == "SSD 64%")
        #expect(MenuBarMetricFormatter.label(for: .network, snapshot: snapshot).hasPrefix("↓ "))
    }

    @Test("Formats Disk label with throughput rate during active I/O")
    func formatsActiveDiskIO() {
        let snapshot = SystemSnapshot(
            cpu: .zero,
            memory: .zero,
            disk: DiskMetrics(
                totalBytes: 1_000_000_000_000,
                usedBytes: 500_000_000_000,
                freeBytes: 500_000_000_000,
                readBytesPerSecond: 15_000_000,
                writeBytesPerSecond: 5_000_000
            ),
            network: .zero
        )

        let label = MenuBarMetricFormatter.label(for: .disk, snapshot: snapshot)
        #expect(label.hasPrefix("SSD "))
        #expect(label.contains("/s"))
    }
}
