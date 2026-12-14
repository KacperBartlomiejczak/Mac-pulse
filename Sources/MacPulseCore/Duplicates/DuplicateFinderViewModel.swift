import AppKit
import Foundation
import Observation

@MainActor
@Observable
public final class DuplicateFinderViewModel {
    /// Pliki mniejsze niż 1 MB pomijamy — skan jest szybszy, a liczy się to, co zajmuje miejsce.
    public static let minimumFileSize: UInt64 = 1_000_000
    /// „Stare pliki” dotyczą tylko dużych plików.
    public static let staleFileMinimumSize: UInt64 = 50_000_000

    public var selectedTab: DuplicateFinderTab = .duplicates
    public var staleAge: StaleFileAge = .sixMonths
    public var isConfirmingTrash = false

    public private(set) var rootURL: URL
    public private(set) var result: DuplicateScanResult?
    public private(set) var progress = DuplicateScanProgress()
    public private(set) var selectedDuplicateIDs: Set<String> = []
    public private(set) var selectedStaleIDs: Set<String> = []
    public private(set) var isScanning = false
    public private(set) var isTrashing = false
    public private(set) var statusBannerMessage: String?

    public let homeURL: URL
    private let provider: any DuplicateFinderProvider
    private let now: @Sendable () -> Date
    private var scanTask: Task<Void, Never>?
    private var scanToken = 0

    public init(
        provider: any DuplicateFinderProvider = LiveDuplicateFinderService(),
        homeURL: URL = FileManager.default.homeDirectoryForCurrentUser,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.provider = provider
        self.homeURL = homeURL.standardizedFileURL
        self.rootURL = homeURL.standardizedFileURL
        self.now = now
    }

    // MARK: - Computed

    public var duplicateGroups: [DuplicateGroup] { result?.duplicateGroups ?? [] }

    public var staleFiles: [ScannedFile] {
        DuplicateFinder.staleFiles(
            in: result?.largeFiles ?? [],
            olderThan: staleAge,
            minimumSize: Self.staleFileMinimumSize,
            now: now()
        )
    }

    public var totalWastedBytes: UInt64 {
        duplicateGroups.reduce(0) { $0 + $1.wastedBytes }
    }

    public var totalStaleBytes: UInt64 {
        staleFiles.reduce(0) { $0 + $1.sizeBytes }
    }

    /// Zaznaczone pliki w aktualnej zakładce (tylko te, które są widoczne).
    public var selectedFiles: [ScannedFile] {
        switch selectedTab {
        case .duplicates:
            return duplicateGroups.flatMap(\.files).filter { selectedDuplicateIDs.contains($0.id) }
        case .staleFiles:
            return staleFiles.filter { selectedStaleIDs.contains($0.id) }
        }
    }

    public var selectedBytes: UInt64 {
        selectedFiles.reduce(0) { $0 + $1.sizeBytes }
    }

    public var canTrash: Bool {
        !isScanning && !isTrashing && !selectedFiles.isEmpty
    }

    public var isShowingHome: Bool { rootURL == homeURL }

    public func isSelected(_ file: ScannedFile) -> Bool {
        switch selectedTab {
        case .duplicates: return selectedDuplicateIDs.contains(file.id)
        case .staleFiles: return selectedStaleIDs.contains(file.id)
        }
    }

    // MARK: - Selection

    public func toggle(_ file: ScannedFile) {
        switch selectedTab {
        case .duplicates:
            if selectedDuplicateIDs.contains(file.id) {
                selectedDuplicateIDs.remove(file.id)
                return
            }
            // Zabezpieczenie: w każdej grupie musi zostać przynajmniej jedna kopia.
            if let group = duplicateGroups.first(where: { $0.files.contains(file) }) {
                let othersSelected = group.files.allSatisfy { $0.id == file.id || selectedDuplicateIDs.contains($0.id) }
                if othersSelected {
                    statusBannerMessage = L10n.text(
                        "Zostaw przynajmniej jedną kopię pliku „\(file.name)”.",
                        en: "Keep at least one copy of \"\(file.name)\"."
                    )
                    return
                }
            }
            selectedDuplicateIDs.insert(file.id)
        case .staleFiles:
            if selectedStaleIDs.contains(file.id) {
                selectedStaleIDs.remove(file.id)
            } else {
                selectedStaleIDs.insert(file.id)
            }
        }
    }

    /// Duplikaty: zaznacza wszystkie kopie poza oryginałem. Stare pliki: zaznacza wszystkie.
    public func selectAll() {
        switch selectedTab {
        case .duplicates: selectedDuplicateIDs = Self.copiesExcludingOriginals(duplicateGroups)
        case .staleFiles: selectedStaleIDs = Set(staleFiles.map(\.id))
        }
    }

    public func deselectAll() {
        switch selectedTab {
        case .duplicates: selectedDuplicateIDs = []
        case .staleFiles: selectedStaleIDs = []
        }
    }

    static func copiesExcludingOriginals(_ groups: [DuplicateGroup]) -> Set<String> {
        Set(groups.flatMap { $0.files.dropFirst().map(\.id) })
    }

    // MARK: - Scanning

    public func chooseFolder() {
        let panel = NSOpenPanel()
        panel.title = L10n.text("Wybierz folder do przeszukania", en: "Choose folder to search")
        panel.prompt = L10n.text("Szukaj w tym folderze", en: "Search This Folder")
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = rootURL

        if panel.runModal() == .OK, let url = panel.url {
            setRoot(url)
            startScan()
        }
    }

    public func setRoot(_ url: URL) {
        rootURL = url.standardizedFileURL
    }

    public func resetToHome() {
        setRoot(homeURL)
    }

    public func startScan() {
        scanTask?.cancel()
        scanTask = Task { [weak self] in
            await self?.scanNow()
        }
    }

    public func cancelScan() {
        scanTask?.cancel()
        scanTask = nil
        scanToken += 1
        isScanning = false
    }

    public func scanNow() async {
        scanToken += 1
        let token = scanToken
        isScanning = true
        statusBannerMessage = nil
        progress = DuplicateScanProgress()

        do {
            let scanned = try await provider.scan(
                root: rootURL,
                minimumSize: Self.minimumFileSize,
                largeFileMinimumSize: Self.staleFileMinimumSize
            ) { [weak self] update in
                Task { @MainActor [weak self] in
                    guard let self, self.scanToken == token, self.isScanning else { return }
                    self.progress = update
                }
            }
            guard token == scanToken else { return }
            result = scanned
            selectedDuplicateIDs = Self.copiesExcludingOriginals(scanned.duplicateGroups)
            selectedStaleIDs = []
        } catch is CancellationError {
            // Anulowane przez użytkownika lub nowy skan — nic nie pokazujemy.
        } catch {
            if token == scanToken {
                statusBannerMessage = error.localizedDescription
            }
        }

        if token == scanToken {
            isScanning = false
        }
    }

    // MARK: - Trash

    public func requestTrash() {
        guard canTrash else { return }
        isConfirmingTrash = true
    }

    public func cancelTrash() {
        isConfirmingTrash = false
    }

    public func confirmTrash() async {
        isConfirmingTrash = false
        guard canTrash, let current = result else { return }

        isTrashing = true
        statusBannerMessage = nil
        let outcome = await provider.moveToTrash(selectedFiles)

        result = current.removing(fileIDs: outcome.trashedFileIDs)
        selectedDuplicateIDs.subtract(outcome.trashedFileIDs)
        selectedStaleIDs.subtract(outcome.trashedFileIDs)
        // Po usunięciu grupa mogła zostać z samymi zaznaczonymi plikami — odznaczamy oryginał.
        for group in duplicateGroups where group.files.allSatisfy({ selectedDuplicateIDs.contains($0.id) }) {
            if let original = group.original { selectedDuplicateIDs.remove(original.id) }
        }

        let size = ByteFormatter.formatBytes(outcome.reclaimedBytes)
        var message = L10n.text(
            "Przeniesiono \(outcome.trashedFileIDs.count) plików do Kosza. Odzyskano \(size).",
            en: "Moved \(outcome.trashedFileIDs.count) files to Trash. Reclaimed \(size)."
        )
        if outcome.failedCount > 0 {
            message += " " + L10n.text(
                "Nie udało się usunąć \(outcome.failedCount) plików.",
                en: "\(outcome.failedCount) files could not be removed."
            )
        }
        statusBannerMessage = message
        isTrashing = false
    }

    // MARK: - Misc

    public func quickLook(_ file: ScannedFile) {
        QuickLookPreviewController.shared.preview(url: file.url)
    }

    public func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    public func clearStatusBanner() {
        statusBannerMessage = nil
    }
}
