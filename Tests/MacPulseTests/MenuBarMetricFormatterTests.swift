import AppKit
import Foundation
import MacPulseCore
import Testing

@Suite("MenuBarMetricFormatter Tests")
struct MenuBarMetricFormatterTests {
    private let sampleSnapshot = SystemSnapshot(
        cpu: CPUMetrics(
            totalUsagePercent: 14.4,
            userPercent: 9.0,
            systemPercent: 5.4,
            idlePercent: 85.6,
            coreCount: 8
        ),
        memory: MemoryMetrics(
            totalBytes: 8 * 1_073_741_824,
            usedBytes: 5_905_580_032, // 5.5 GB
            activeBytes: 3_000_000_000,
            wiredBytes: 1_500_000_000,
            compressedBytes: 1_405_580_032,
            freeBytes: 2_684_354_560
        ),
        disk: DiskMetrics(
            totalBytes: 256 * 1_073_741_824,
            usedBytes: 80 * 1_073_741_824,
            freeBytes: 176 * 1_073_741_824,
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

    @Test("Returns readable placeholders when snapshot is nil", arguments: WidgetMetricKind.allCases)
    func placeholdersWhenNil(kind: WidgetMetricKind) {
        let pct = MenuBarMetricFormatter.label(for: kind, snapshot: nil, format: .percentage)
        let cap = MenuBarMetricFormatter.label(for: kind, snapshot: nil, format: .capacity)
        #expect(pct == MenuBarMetricFormatter.placeholder(for: kind, format: .percentage))
        #expect(cap == MenuBarMetricFormatter.placeholder(for: kind, format: .capacity))
    }

    @Test("Formats metrics cleanly in percentage mode")
    func formatsPercentageMode() {
        #expect(MenuBarMetricFormatter.label(for: .cpu, snapshot: sampleSnapshot, format: .percentage) == "14%")
        #expect(MenuBarMetricFormatter.label(for: .memory, snapshot: sampleSnapshot, format: .percentage) == "69%")
        #expect(MenuBarMetricFormatter.label(for: .disk, snapshot: sampleSnapshot, format: .percentage) == "31%")
        #expect(MenuBarMetricFormatter.label(for: .network, snapshot: sampleSnapshot, format: .percentage).hasPrefix("↓ "))
    }

    @Test("Formats RAM and Disk as used GB in capacity mode")
    func formatsCapacityMode() {
        #expect(MenuBarMetricFormatter.label(for: .cpu, snapshot: sampleSnapshot, format: .capacity) == "14%")
        #expect(MenuBarMetricFormatter.label(for: .memory, snapshot: sampleSnapshot, format: .capacity) == "5.5 GB")
        #expect(MenuBarMetricFormatter.label(for: .disk, snapshot: sampleSnapshot, format: .capacity) == "80.0 GB")
    }

    @Test("Shows upload speed when download is zero and upload is active")
    func formatsUploadOnlyNetwork() {
        let uploadOnly = SystemSnapshot(
            cpu: .zero,
            memory: .zero,
            disk: .zero,
            network: NetworkMetrics(
                downloadBytesPerSecond: 0,
                uploadBytesPerSecond: 1_048_576,
                totalReceivedBytes: 0,
                totalSentBytes: 1_048_576
            )
        )
        #expect(MenuBarMetricFormatter.label(for: .network, snapshot: uploadOnly, format: .percentage).hasPrefix("↑ "))
    }

    @Test("Fixed Menu Bar slot length accommodates formatted values without horizontal jitter", arguments: WidgetMetricKind.allCases)
    @MainActor
    func fixedLengthAccommodatesValues(kind: WidgetMetricKind) {
        for format in MenuBarValueFormat.allCases {
            let slotLength = MenuBarStatusManager.fixedLength(for: kind, format: format)
            let sampleText = MenuBarMetricFormatter.label(for: kind, snapshot: sampleSnapshot, format: format)
            let renderedWidth = (sampleText as NSString).size(
                withAttributes: [.font: MenuBarStatusManager.titleFont]
            ).width

            #expect(slotLength > renderedWidth + 18)
            #expect(slotLength == MenuBarStatusManager.fixedLength(for: kind, format: format))
        }
    }
}
