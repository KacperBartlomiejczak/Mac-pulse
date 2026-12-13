import AppKit
import Foundation
import Observation

@MainActor
@Observable
public final class DiskScannerViewModel {
    public var selectedDirectoryURL: URL
    public var sizeThreshold: DiskScanSizeThreshold = .fiftyMB
    public var viewMode: DiskScanViewMode = .list
    public var itemKind: DiskScanItemKind = .file
    public var selectedCategory: DiskFileCategory = .all
    public var searchText = ""
    public var sortField: DiskScanSortField = .size
    public var sortDirection: ProcessSortDirection = .descending
    public var selectedEntryID: String?
    public var selectedTreemapNodeID: String?

    public private(set) var isScanning = false
    public private(set) var progress = DiskScanProgress()
    public private(set) var files: [DiskScanEntry] = []
    public private(set) var folders: [DiskScanEntry] = []
    public private(set) var rootNode: DiskTreemapNode?
    public private(set) var treemapNavigationPath: [String] = []
    public private(set) var lastScanCompletedAt: Date?
    public private(set) var reclaimedBytesSession: UInt64 = 0
    public private(set) var statusBannerMessage: String?
    public var pendingTrashEntry: DiskScanEntry?

    private let scannerProvider: any DiskScannerProvider
    private let maxResults: Int
    private var scanTask: Task<Void, Never>?

    public init(
        scannerProvider: any DiskScannerProvider,
        initialDirectory: URL = DiskScanLocationPreset.home.url,
        maxResults: Int = 250
    ) {
        self.scannerProvider = scannerProvider
        self.selectedDirectoryURL = initialDirectory.standardizedFileURL
        self.maxResults = maxResults
    }

    public func selectDirectory(_ url: URL) {
        selectedDirectoryURL = url.standardizedFileURL
    }

    public func chooseDirectory() {
        let panel = NSOpenPanel()
        panel.title = L10n.text("Wybierz katalog do przeskanowania", en: "Choose folder to scan")
        panel.prompt = L10n.text("Skanuj ten katalog", en: "Scan This Folder")
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = selectedDirectoryURL

        if panel.runModal() == .OK, let url = panel.url {
            selectedDirectoryURL = url.standardizedFileURL
            startScan()
        }
    }

    public func startScan() {
        scanTask?.cancel()
        scanTask = Task { [weak self] in
            guard let self else { return }
            await self.scanNow()
        }
    }

    public func scanNow() async {
        isScanning = true
        statusBannerMessage = nil
        progress = DiskScanProgress(currentPath: selectedDirectoryURL.path)

        let directory = selectedDirectoryURL
        let threshold = sizeThreshold.rawValue
        let limit = maxResults

        let result = await scannerProvider.scan(
            directory: directory,
            minimumFileSizeBytes: threshold,
            maxResults: limit
        ) { [weak self] snapshot in
            Task { @MainActor [weak self] in
                guard let self, self.isScanning else { return }
                self.progress = snapshot
            }
        }

        progress = result.progress
        files = result.files
        folders = result.folders
        rootNode = result.rootNode
        treemapNavigationPath = result.rootNode.map { [$0.id] } ?? []
        selectedTreemapNodeID = nil
        lastScanCompletedAt = result.completedAt
        isScanning = false
        scanTask = nil

        if result.wasCancelled {
            statusBannerMessage = L10n.text(
                "Skanowanie zostało zatrzymane. Wyświetlono dotychczas znalezione wyniki.",
                en: "Scan stopped. Showing results found so far."
            )
        }
    }

    public func cancelScan() {
        scanTask?.cancel()
        scanTask = nil
    }

    public func toggleSort(for field: DiskScanSortField) {
        if sortField == field {
            sortDirection = sortDirection.toggled
        } else {
            sortField = field
            sortDirection = field.defaultDirection
        }
    }

    public func revealInFinder(entry: DiskScanEntry) {
        NSWorkspace.shared.activateFileViewerSelecting([entry.url])
    }

    public func quickLook(entry: DiskScanEntry) {
        QuickLookPreviewController.shared.preview(url: entry.url)
    }

    public func requestMoveToTrash(entry: DiskScanEntry) {
        pendingTrashEntry = entry
    }

    public func cancelMoveToTrash() {
        pendingTrashEntry = nil
    }

    public func confirmMoveToTrash() async {
        guard let entry = pendingTrashEntry else { return }
        pendingTrashEntry = nil

        do {
            _ = try await scannerProvider.moveToTrash(url: entry.url)
            files.removeAll { $0.id == entry.id || $0.path.hasPrefix(entry.path + "/") }
            folders.removeAll { $0.id == entry.id || $0.path.hasPrefix(entry.path + "/") }
            if let existingRoot = rootNode {
                rootNode = existingRoot.removing(path: entry.path)
                syncTreemapNavigationWithRoot()
            }
            if selectedEntryID == entry.id {
                selectedEntryID = nil
            }
            if let selectedID = selectedTreemapNodeID,
               selectedID == entry.path || selectedID.hasPrefix(entry.path + "/") {
                selectedTreemapNodeID = nil
            }
            reclaimedBytesSession &+= entry.sizeBytes
            statusBannerMessage = L10n.text(
                "Przeniesiono „\(entry.name)” (\(ByteFormatter.formatBytes(entry.sizeBytes))) do Kosza.",
                en: "Moved “\(entry.name)” (\(ByteFormatter.formatBytes(entry.sizeBytes))) to Trash."
            )
        } catch {
            statusBannerMessage = L10n.text(
                "Nie udało się przenieść „\(entry.name)” do Kosza — sprawdź uprawnienia do pliku.",
                en: "Could not move “\(entry.name)” to Trash — check file permissions."
            )
        }
    }

    public func clearStatusBanner() {
        statusBannerMessage = nil
    }

    public func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Treemap Navigation & Actions

    public func drillIntoTreemap(node: DiskTreemapNode) {
        guard node.canDrillDown else { return }
        if treemapNavigationPath.last != node.id {
            treemapNavigationPath.append(node.id)
        }
        selectedTreemapNodeID = nil
    }

    public func navigateTreemap(to nodeID: String) {
        guard let index = treemapNavigationPath.firstIndex(of: nodeID) else { return }
        treemapNavigationPath = Array(treemapNavigationPath.prefix(index + 1))
        selectedTreemapNodeID = nil
    }

    public func navigateTreemapUp() {
        guard treemapNavigationPath.count > 1 else { return }
        treemapNavigationPath.removeLast()
        selectedTreemapNodeID = nil
    }

    public func resetTreemapNavigation() {
        treemapNavigationPath = rootNode.map { [$0.id] } ?? []
        selectedTreemapNodeID = nil
    }

    public func revealInFinder(node: DiskTreemapNode) {
        guard !node.isAggregatedOther else { return }
        revealInFinder(entry: node.toDiskScanEntry())
    }

    public func quickLook(node: DiskTreemapNode) {
        guard !node.isAggregatedOther else { return }
        quickLook(entry: node.toDiskScanEntry())
    }

    public func requestMoveToTrash(node: DiskTreemapNode) {
        guard !node.isAggregatedOther else { return }
        requestMoveToTrash(entry: node.toDiskScanEntry())
    }

    public var treemapBreadcrumbs: [DiskTreemapNode] {
        guard let root = rootNode else { return [] }
        var crumbs: [DiskTreemapNode] = [root]
        var current = root

        for nodeID in treemapNavigationPath.dropFirst() {
            if let next = current.children.first(where: { $0.id == nodeID }) {
                crumbs.append(next)
                current = next
            } else {
                break
            }
        }
        return crumbs
    }

    public var currentTreemapNode: DiskTreemapNode? {
        treemapBreadcrumbs.last
    }

    public var canNavigateTreemapUp: Bool {
        treemapBreadcrumbs.count > 1
    }

    public var treemapDisplayChildren: [DiskTreemapNode] {
        guard let current = currentTreemapNode else { return [] }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return current.children }

        return current.children.filter { node in
            node.name.lowercased().contains(query) || node.path.lowercased().contains(query)
        }
    }

    public var selectedTreemapNode: DiskTreemapNode? {
        guard let selectedID = selectedTreemapNodeID else { return nil }
        return treemapDisplayChildren.first { $0.id == selectedID }
    }

    private func syncTreemapNavigationWithRoot() {
        guard let root = rootNode else {
            treemapNavigationPath = []
            selectedTreemapNodeID = nil
            return
        }

        var validPath: [String] = [root.id]
        var current = root
        for nodeID in treemapNavigationPath.dropFirst() {
            if let next = current.children.first(where: { $0.id == nodeID }) {
                validPath.append(next.id)
                current = next
            } else {
                break
            }
        }
        treemapNavigationPath = validPath
    }

    // MARK: - Derived Data

    public var hasScanned: Bool {
        lastScanCompletedAt != nil
    }

    public var activeItems: [DiskScanEntry] {
        switch itemKind {
        case .file:
            return files
        case .folder:
            return folders
        }
    }

    public var filteredItems: [DiskScanEntry] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        let filtered = activeItems.filter { entry in
            if itemKind == .file && selectedCategory != .all && entry.category != selectedCategory {
                return false
            }

            guard !query.isEmpty else { return true }
            if entry.name.lowercased().contains(query) { return true }
            if entry.path.lowercased().contains(query) { return true }
            return false
        }

        return filtered.sorted { lhs, rhs in
            compare(lhs, rhs)
        }
    }

    public var largestItemSize: UInt64 {
        filteredItems.map(\.sizeBytes).max() ?? 0
    }

    public var totalFilteredBytes: UInt64 {
        filteredItems.reduce(0) { $0 &+ $1.sizeBytes }
    }

    public var largestItem: DiskScanEntry? {
        activeItems.max { lhs, rhs in
            if lhs.sizeBytes == rhs.sizeBytes {
                return lhs.path > rhs.path
            }
            return lhs.sizeBytes < rhs.sizeBytes
        }
    }

    private func compare(_ lhs: DiskScanEntry, _ rhs: DiskScanEntry) -> Bool {
        let ascending = sortDirection == .ascending

        switch sortField {
        case .size:
            if lhs.sizeBytes != rhs.sizeBytes {
                return ascending ? lhs.sizeBytes < rhs.sizeBytes : lhs.sizeBytes > rhs.sizeBytes
            }
            return lhs.path < rhs.path

        case .name:
            let order = lhs.name.localizedCaseInsensitiveCompare(rhs.name)
            if order != .orderedSame {
                return ascending ? order == .orderedAscending : order == .orderedDescending
            }
            return lhs.sizeBytes > rhs.sizeBytes

        case .modifiedDate:
            let lhsDate = lhs.modifiedDate ?? .distantPast
            let rhsDate = rhs.modifiedDate ?? .distantPast
            if lhsDate != rhsDate {
                return ascending ? lhsDate < rhsDate : lhsDate > rhsDate
            }
            return lhs.sizeBytes > rhs.sizeBytes
        }
    }
}
