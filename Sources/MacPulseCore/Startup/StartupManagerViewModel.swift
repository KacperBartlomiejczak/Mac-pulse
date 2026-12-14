import AppKit
import Foundation
import Observation

@MainActor
@Observable
public final class StartupManagerViewModel {
    public var selectedCategoryFilter: StartupItemCategory?
    public var showOnlyEnabled = false
    public var searchText = ""
    public var itemPendingTrash: StartupItem?

    public private(set) var items: [StartupItem] = []
    public private(set) var isLoading = false
    public private(set) var hasLoaded = false
    public private(set) var busyItemIDs: Set<String> = []
    public private(set) var lastScannedAt: Date?
    public private(set) var statusBannerMessage: String?

    private let provider: any StartupManagerProvider

    public init(provider: any StartupManagerProvider = LiveStartupManagerService()) {
        self.provider = provider
    }

    // MARK: - Computed Metrics

    public var totalCount: Int { items.count }

    public var enabledCount: Int {
        items.filter(\.isEnabled).count
    }

    public var runningCount: Int {
        items.filter {
            if case .running = $0.status { return true }
            return false
        }.count
    }

    public var manageableCount: Int {
        items.filter(\.isManageable).count
    }

    public func itemCount(for category: StartupItemCategory) -> Int {
        items.filter { $0.category == category }.count
    }

    public var filteredItems: [StartupItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        return items.filter { item in
            if let category = selectedCategoryFilter, item.category != category {
                return false
            }
            if showOnlyEnabled && !item.isEnabled {
                return false
            }
            if !query.isEmpty {
                let matchesName = item.displayName.localizedCaseInsensitiveContains(query)
                let matchesLabel = item.label.localizedCaseInsensitiveContains(query)
                let matchesVendor = item.vendorName?.localizedCaseInsensitiveContains(query) ?? false
                let matchesPath = item.primaryPath?.localizedCaseInsensitiveContains(query) ?? false
                if !matchesName && !matchesLabel && !matchesVendor && !matchesPath {
                    return false
                }
            }
            return true
        }
    }

    public func isItemBusy(_ itemID: String) -> Bool {
        busyItemIDs.contains(itemID)
    }

    // MARK: - Actions

    public func loadIfNeeded() async {
        guard !hasLoaded, !isLoading else { return }
        await refresh()
    }

    public func refresh() async {
        guard !isLoading else { return }
        isLoading = true
        let summary = await provider.scanItems()
        items = summary.items
        lastScannedAt = summary.scannedAt
        hasLoaded = true
        isLoading = false
    }

    public func setEnabled(_ enabled: Bool, for item: StartupItem) async {
        guard item.isManageable else {
            statusBannerMessage = StartupManagerError.notManageable.localizedDescription
            return
        }
        guard !busyItemIDs.contains(item.id) else { return }

        busyItemIDs.insert(item.id)
        statusBannerMessage = nil

        do {
            try await provider.setEnabled(enabled, item: item)
            let summary = await provider.scanItems()
            items = summary.items
            lastScannedAt = summary.scannedAt
            statusBannerMessage = enabled
                ? L10n.text(
                    "Włączono agenta „\(item.displayName)”.",
                    en: "Enabled agent \"\(item.displayName)\"."
                )
                : L10n.text(
                    "Wyłączono agenta „\(item.displayName)”. Nie uruchomi się przy następnym starcie.",
                    en: "Disabled agent \"\(item.displayName)\". It will not start at next login."
                )
        } catch {
            statusBannerMessage = error.localizedDescription
        }

        busyItemIDs.remove(item.id)
    }

    public func requestMoveToTrash(_ item: StartupItem) {
        guard item.isManageable else {
            statusBannerMessage = StartupManagerError.notManageable.localizedDescription
            return
        }
        itemPendingTrash = item
    }

    public func cancelMoveToTrash() {
        itemPendingTrash = nil
    }

    public func confirmMoveToTrash() async {
        guard let item = itemPendingTrash else { return }
        itemPendingTrash = nil
        guard !busyItemIDs.contains(item.id) else { return }

        busyItemIDs.insert(item.id)
        statusBannerMessage = nil

        do {
            try await provider.moveToTrash(item: item)
            items.removeAll { $0.id == item.id }
            statusBannerMessage = L10n.text(
                "Przeniesiono „\(item.displayName)” do Kosza macOS.",
                en: "Moved \"\(item.displayName)\" to macOS Trash."
            )
        } catch {
            statusBannerMessage = error.localizedDescription
        }

        busyItemIDs.remove(item.id)
    }

    public func revealInFinder(_ item: StartupItem) {
        guard let url = item.revealURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    public func openLoginItemsSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    public func clearStatusBanner() {
        statusBannerMessage = nil
    }
}
