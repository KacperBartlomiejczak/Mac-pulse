import AppKit
import Foundation
import Observation

@MainActor
@Observable
public final class DiskScannerViewModel {
    public var selectedDirectoryURL: URL
    public var sizeThreshold: DiskScanSizeThreshold = .fiftyMB
    public var itemKind: DiskScanItemKind = .file
    public var selectedCategory: DiskFileCategory = .all
    public var searchText = ""
    public var sortField: DiskScanSortField = .size
    public var sortDirection: ProcessSortDirection = .descending
    public var selectedEntryID: String?

    public private(set) var isScanning = false
    public private(set) var progress = DiskScanProgress()
    public private(set) var files: [DiskScanEntry] = []
    public private(set) var folders: [DiskScanEntry] = []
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
        panel.title = "Wybierz katalog do przeskanowania"
        panel.prompt = "Skanuj ten katalog"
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
        lastScanCompletedAt = result.completedAt
        isScanning = false
        scanTask = nil

        if result.wasCancelled {
            statusBannerMessage = "Skanowanie zostało zatrzymane. Wyświetlono dotychczas znalezione wyniki."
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
            if selectedEntryID == entry.id {
                selectedEntryID = nil
            }
            reclaimedBytesSession &+= entry.sizeBytes
            statusBannerMessage = "Przeniesiono „\(entry.name)” (\(ByteFormatter.formatBytes(entry.sizeBytes))) do Kosza."
        } catch {
            statusBannerMessage = "Nie udało się przenieść „\(entry.name)” do Kosza — sprawdź uprawnienia do pliku."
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
