import Foundation
import MacPulseCore
import Testing

private final class MockJunkCleanerProvider: JunkCleanerProvider, @unchecked Sendable {
    var summaryToReturn: JunkScanSummary
    var failingItemIDs: Set<String> = []
    private(set) var trashedItems: [JunkItem] = []

    init(summary: JunkScanSummary) {
        self.summaryToReturn = summary
    }

    func scan(onProgress: @escaping @Sendable (String) -> Void) async -> JunkScanSummary {
        onProgress("Cache aplikacji")
        return summaryToReturn
    }

    func moveToTrash(items: [JunkItem]) async -> JunkCleanupResult {
        trashedItems.append(contentsOf: items)
        var cleaned = Set<String>()
        var reclaimed: UInt64 = 0
        var failed = 0

        for item in items {
            if failingItemIDs.contains(item.id) {
                failed += 1
            } else {
                cleaned.insert(item.id)
                reclaimed &+= item.sizeBytes
            }
        }

        return JunkCleanupResult(
            cleanedItemIDs: cleaned,
            reclaimedBytes: reclaimed,
            failedCount: failed
        )
    }
}

@Suite("JunkCleanerViewModel")
@MainActor
struct JunkCleanerViewModelTests {
    private func makeFixtureSummary() -> JunkScanSummary {
        let items = [
            JunkItem(
                url: URL(fileURLWithPath: "/Users/test/Library/Developer/Xcode/DerivedData/App"),
                category: .developerCaches,
                sizeBytes: 1_000_000_000,
                itemCount: 420
            ),
            JunkItem(
                url: URL(fileURLWithPath: "/Users/test/Library/Caches/com.google.Chrome"),
                category: .userCaches,
                sizeBytes: 300_000_000,
                itemCount: 150
            ),
            JunkItem(
                url: URL(fileURLWithPath: "/Users/test/Downloads/Installer.dmg"),
                category: .installers,
                sizeBytes: 500_000_000,
                itemCount: 1
            )
        ]

        return JunkScanSummary(
            items: items,
            scannedLocationsCount: 4,
            permissionDeniedCount: 1
        )
    }

    @Test("Pre-selects safe categories by default and leaves installers unselected")
    func preSelectsSafeCategoriesAndFilters() async {
        let provider = MockJunkCleanerProvider(summary: makeFixtureSummary())
        let viewModel = JunkCleanerViewModel(cleanerProvider: provider)

        await viewModel.scanNow()

        #expect(viewModel.hasScanned == true)
        #expect(viewModel.totalFoundBytes == 1_800_000_000)
        #expect(viewModel.selectedItems.count == 2)
        #expect(viewModel.selectedTotalBytes == 1_300_000_000)
        #expect(viewModel.isCategoryFullySelected(.developerCaches) == true)
        #expect(viewModel.isCategoryFullySelected(.installers) == false)

        viewModel.selectedCategoryFilter = .installers
        #expect(viewModel.filteredItems.map(\.name) == ["Installer.dmg"])

        viewModel.selectedCategoryFilter = nil
        viewModel.searchText = "chrome"
        #expect(viewModel.filteredItems.map(\.name) == ["com.google.Chrome"])
    }

    @Test("Moves selected items to Trash and tracks reclaimed bytes and partial failures")
    func cleansSelectedItemsAndHandlesPartialFailure() async throws {
        let summary = makeFixtureSummary()
        let provider = MockJunkCleanerProvider(summary: summary)
        let chromeItem = try #require(summary.items.first { $0.category == .userCaches })
        provider.failingItemIDs = [chromeItem.id]

        let viewModel = JunkCleanerViewModel(cleanerProvider: provider)
        await viewModel.scanNow()

        viewModel.requestCleanup()
        #expect(viewModel.isCleanupConfirmationPresented == true)

        await viewModel.confirmCleanup()

        #expect(viewModel.isCleanupConfirmationPresented == false)
        #expect(viewModel.reclaimedBytesSession == 1_000_000_000)
        #expect(viewModel.items.count == 2) // Chrome failed, Installer was unselected
        let message = viewModel.statusBannerMessage ?? ""
        #expect(message.contains("Pominięto 1") || message.contains("Skipped 1"))
    }
}
