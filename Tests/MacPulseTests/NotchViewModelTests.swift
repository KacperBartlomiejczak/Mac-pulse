import Foundation
import MacPulseCore
import Testing

@Suite("NotchViewModel state & interactions")
@MainActor
struct NotchViewModelTests {
    @Test("Updates snapshot and detects critical load alerts")
    func updatesSnapshotAndDetectsAlerts() {
        let criticalSnapshot = SystemSnapshot(
            cpu: CPUMetrics(totalUsagePercent: 88, userPercent: 70, systemPercent: 18, idlePercent: 12, coreCount: 10),
            memory: MemoryMetrics(
                totalBytes: 16 * 1_073_741_824,
                usedBytes: 10 * 1_073_741_824,
                activeBytes: 6 * 1_073_741_824,
                wiredBytes: 2 * 1_073_741_824,
                compressedBytes: 2 * 1_073_741_824,
                freeBytes: 6 * 1_073_741_824
            ),
            disk: DiskMetrics(
                totalBytes: 500 * 1_073_741_824,
                usedBytes: 200 * 1_073_741_824,
                freeBytes: 300 * 1_073_741_824,
                readBytesPerSecond: 10_485_760,
                writeBytesPerSecond: 4_194_304
            ),
            network: NetworkMetrics(
                downloadBytesPerSecond: 2_097_152,
                uploadBytesPerSecond: 512_000,
                totalReceivedBytes: 100_000,
                totalSentBytes: 50_000
            )
        )

        let viewModel = NotchViewModel()
        viewModel.updateSnapshot(criticalSnapshot)

        #expect(viewModel.snapshot == criticalSnapshot)
        #expect(viewModel.cpuLoadLevel == .critical)
        #expect(viewModel.memoryLoadLevel == .elevated)
        #expect(viewModel.diskLoadLevel == .optimal)
        #expect(viewModel.hasCriticalAlert)
    }

    @Test("Expands on hover and collapses after unhover debounce")
    func expandsOnHoverAndCollapses() async {
        let viewModel = NotchViewModel(collapseDebounce: .milliseconds(20))

        var observedModes: [NotchDisplayMode] = []
        viewModel.onDisplayModeChanged = { observedModes.append($0) }

        #expect(viewModel.displayMode == .compact)

        viewModel.setHovered(true)
        #expect(viewModel.displayMode == .expanded)

        viewModel.setHovered(false)
        try? await Task.sleep(for: .milliseconds(60))

        #expect(viewModel.displayMode == .compact)
        #expect(observedModes == [.expanded, .compact])
    }

    @Test("Stays expanded when pinned even after pointer leaves")
    func staysExpandedWhenPinned() async {
        let viewModel = NotchViewModel(collapseDebounce: .milliseconds(15))

        viewModel.togglePinnedExpanded()
        #expect(viewModel.isPinnedExpanded)
        #expect(viewModel.displayMode == .expanded)

        viewModel.setHovered(false)
        try? await Task.sleep(for: .milliseconds(40))

        #expect(viewModel.displayMode == .expanded)

        viewModel.collapse()
        #expect(!viewModel.isPinnedExpanded)
        #expect(viewModel.displayMode == .compact)
    }

    @Test("Persists isNotchEnabled setting in WidgetSettingsStore")
    func persistsNotchSetting() throws {
        let suiteName = "MacPulse.NotchTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = WidgetSettingsStore(userDefaults: defaults)
        #expect(store.isNotchEnabled)

        store.isNotchEnabled = false
        let reloaded = WidgetSettingsStore(userDefaults: defaults)
        #expect(!reloaded.isNotchEnabled)
    }
}
