import AppKit
import Foundation
import Observation

@MainActor
@Observable
public final class JunkCleanerViewModel {
    public var selectedCategoryFilter: JunkCategory?
    public var searchText = ""
    public var selectedItemIDs: Set<String> = []
    public var isCleanupConfirmationPresented = false

    public private(set) var isScanning = false
    public private(set) var isCleaning = false
    public private(set) var currentScanLabel = ""
    public private(set) var items: [JunkItem] = []
    public private(set) var scannedLocationsCount = 0
    public private(set) var permissionDeniedCount = 0
    public private(set) var lastScanCompletedAt: Date?
    public private(set) var reclaimedBytesSession: UInt64 = 0
    public private(set) var statusBannerMessage: String?

    private let cleanerProvider: any JunkCleanerProvider
    private var scanTask: Task<Void, Never>?

    public init(cleanerProvider: any JunkCleanerProvider) {
        self.cleanerProvider = cleanerProvider
    }

    public func startScan() {
        guard !isCleaning else { return }
        scanTask?.cancel()
        scanTask = Task { [weak self] in
            guard let self else { return }
            await self.scanNow()
        }
    }

    public func scanNow() async {
        isScanning = true
        statusBannerMessage = nil
        currentScanLabel = L10n.text("Przygotowanie skanowania…", en: "Preparing scan…")

        let summary = await cleanerProvider.scan { [weak self] label in
            Task { @MainActor [weak self] in
                guard let self, self.isScanning else { return }
                self.currentScanLabel = label
            }
        }

        items = summary.items
        scannedLocationsCount = summary.scannedLocationsCount
        permissionDeniedCount = summary.permissionDeniedCount
        lastScanCompletedAt = summary.completedAt
        selectedItemIDs = Set(
            summary.items
                .filter { $0.category.isSelectedByDefault }
                .map(\.id)
        )
        isScanning = false
        currentScanLabel = ""
        scanTask = nil

        if summary.wasCancelled {
            statusBannerMessage = L10n.text(
                "Skanowanie zostało zatrzymane. Wyświetlono dotychczas znalezione elementy.",
                en: "Scan stopped. Showing items found so far."
            )
        }
    }

    public func cancelScan() {
        scanTask?.cancel()
        scanTask = nil
    }

    // MARK: - Selection

    public func toggleItemSelection(_ itemID: String) {
        if selectedItemIDs.contains(itemID) {
            selectedItemIDs.remove(itemID)
        } else {
            selectedItemIDs.insert(itemID)
        }
    }

    public func toggleCategorySelection(_ category: JunkCategory) {
        let categoryIDs = Set(items.filter { $0.category == category }.map(\.id))
        guard !categoryIDs.isEmpty else { return }

        if categoryIDs.isSubset(of: selectedItemIDs) {
            selectedItemIDs.subtract(categoryIDs)
        } else {
            selectedItemIDs.formUnion(categoryIDs)
        }
    }

    public func selectAllSafe() {
        selectedItemIDs = Set(items.filter { $0.category.isSelectedByDefault }.map(\.id))
    }

    public func deselectAll() {
        selectedItemIDs.removeAll()
    }

    // MARK: - Safe Cleanup (Move to Trash)

    public func requestCleanup() {
        guard !selectedItems.isEmpty, !isScanning, !isCleaning else { return }
        isCleanupConfirmationPresented = true
    }

    public func cancelCleanup() {
        isCleanupConfirmationPresented = false
    }

    public func confirmCleanup() async {
        let targets = selectedItems
        isCleanupConfirmationPresented = false
        guard !targets.isEmpty else { return }

        isCleaning = true
        let result = await cleanerProvider.moveToTrash(items: targets)

        items.removeAll { result.cleanedItemIDs.contains($0.id) }
        selectedItemIDs.subtract(result.cleanedItemIDs)
        reclaimedBytesSession &+= result.reclaimedBytes
        isCleaning = false

        if result.cleanedItemIDs.isEmpty && result.failedCount > 0 {
            statusBannerMessage = L10n.text(
                "Nie udało się przenieść wybranych elementów do Kosza — sprawdź uprawnienia.",
                en: "Could not move selected items to Trash — check permissions."
            )
        } else if result.failedCount > 0 {
            statusBannerMessage = L10n.text(
                "Przeniesiono \(result.cleanedItemIDs.count) elementów (\(ByteFormatter.formatBytes(result.reclaimedBytes))) do Kosza. Pominięto \(result.failedCount) z powodu uprawnień.",
                en: "Moved \(result.cleanedItemIDs.count) items (\(ByteFormatter.formatBytes(result.reclaimedBytes))) to Trash. Skipped \(result.failedCount) due to permissions."
            )
        } else {
            statusBannerMessage = L10n.text(
                "Przeniesiono \(result.cleanedItemIDs.count) elementów (\(ByteFormatter.formatBytes(result.reclaimedBytes))) do Kosza macOS.",
                en: "Moved \(result.cleanedItemIDs.count) items (\(ByteFormatter.formatBytes(result.reclaimedBytes))) to macOS Trash."
            )
        }
    }

    public func revealInFinder(item: JunkItem) {
        NSWorkspace.shared.activateFileViewerSelecting([item.url])
    }

    public func clearStatusBanner() {
        statusBannerMessage = nil
    }

    public func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Derived Data

    public var hasScanned: Bool {
        lastScanCompletedAt != nil
    }

    public var totalFoundBytes: UInt64 {
        items.reduce(0) { $0 &+ $1.sizeBytes }
    }

    public var selectedItems: [JunkItem] {
        items.filter { selectedItemIDs.contains($0.id) }
    }

    public var selectedTotalBytes: UInt64 {
        selectedItems.reduce(0) { $0 &+ $1.sizeBytes }
    }

    public var filteredItems: [JunkItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return items.filter { item in
            if let filter = selectedCategoryFilter, item.category != filter {
                return false
            }
            guard !query.isEmpty else { return true }
            return item.name.lowercased().contains(query)
                || item.path.lowercased().contains(query)
                || item.category.title.lowercased().contains(query)
        }
    }

    public func totalBytes(for category: JunkCategory) -> UInt64 {
        items
            .filter { $0.category == category }
            .reduce(0) { $0 &+ $1.sizeBytes }
    }

    public func itemCount(for category: JunkCategory) -> Int {
        items.filter { $0.category == category }.count
    }

    public func isCategoryFullySelected(_ category: JunkCategory) -> Bool {
        let categoryIDs = Set(items.filter { $0.category == category }.map(\.id))
        return !categoryIDs.isEmpty && categoryIDs.isSubset(of: selectedItemIDs)
    }
}
