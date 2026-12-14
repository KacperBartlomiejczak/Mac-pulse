import Foundation
import Testing
@testable import MacPulseCore

private final class MockDuplicateProvider: DuplicateFinderProvider, @unchecked Sendable {
    var result: DuplicateScanResult
    private(set) var trashedFiles: [ScannedFile] = []
    private(set) var scannedRoots: [URL] = []

    init(result: DuplicateScanResult) {
        self.result = result
    }

    func scan(
        root: URL,
        minimumSize: UInt64,
        largeFileMinimumSize: UInt64,
        progress: @escaping @Sendable (DuplicateScanProgress) -> Void
    ) async throws -> DuplicateScanResult {
        scannedRoots.append(root)
        return result
    }

    func moveToTrash(_ files: [ScannedFile]) async -> DuplicateTrashResult {
        trashedFiles = files
        return DuplicateTrashResult(
            trashedFileIDs: Set(files.map(\.id)),
            reclaimedBytes: files.reduce(0) { $0 + $1.sizeBytes },
            failedCount: 0
        )
    }
}

@MainActor
@Suite("DuplicateFinderViewModel")
struct DuplicateFinderViewModelTests {
    private let home = URL(fileURLWithPath: "/Users/test")
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private let original = ScannedFile(url: URL(fileURLWithPath: "/Users/test/a.jpg"), sizeBytes: 2_000_000, creationDate: Date(timeIntervalSince1970: 100))
    private let copy1 = ScannedFile(url: URL(fileURLWithPath: "/Users/test/Downloads/a.jpg"), sizeBytes: 2_000_000, creationDate: Date(timeIntervalSince1970: 200))
    private let copy2 = ScannedFile(url: URL(fileURLWithPath: "/Users/test/Desktop/a.jpg"), sizeBytes: 2_000_000, creationDate: Date(timeIntervalSince1970: 300))
    private let oldMovie = ScannedFile(url: URL(fileURLWithPath: "/Users/test/movie.mov"), sizeBytes: 900_000_000, modificationDate: Date(timeIntervalSince1970: 1_700_000_000))
    private let recentMovie = ScannedFile(url: URL(fileURLWithPath: "/Users/test/new.mov"), sizeBytes: 900_000_000, modificationDate: Date(timeIntervalSince1970: 1_799_000_000))

    private func makeViewModel() -> (DuplicateFinderViewModel, MockDuplicateProvider) {
        let result = DuplicateScanResult(
            rootURL: home,
            scannedFileCount: 5,
            duplicateGroups: [DuplicateGroup(id: "g", sizeBytes: 2_000_000, files: [copy2, original, copy1])],
            largeFiles: [oldMovie, recentMovie]
        )
        let provider = MockDuplicateProvider(result: result)
        let now = self.now
        return (DuplicateFinderViewModel(provider: provider, homeURL: home, now: { now }), provider)
    }

    @Test("Scanning preselects every copy except the oldest original")
    func preselectsCopies() async {
        let (vm, provider) = makeViewModel()
        await vm.scanNow()

        #expect(provider.scannedRoots == [home])
        #expect(vm.selectedDuplicateIDs == [copy1.id, copy2.id])
        #expect(vm.selectedBytes == 4_000_000)
        #expect(vm.totalWastedBytes == 4_000_000)
        #expect(!vm.isScanning)
    }

    @Test("Selecting the last unselected copy of a group is refused")
    func keepsOneCopy() async {
        let (vm, _) = makeViewModel()
        await vm.scanNow()
        vm.toggle(original)

        #expect(!vm.isSelected(original))
        #expect(vm.statusBannerMessage != nil)

        vm.toggle(copy1)
        vm.toggle(original)
        #expect(vm.isSelected(original))
    }

    @Test("Stale files follow the chosen age and start unselected")
    func staleFilesTab() async {
        let (vm, _) = makeViewModel()
        await vm.scanNow()
        vm.selectedTab = .staleFiles

        #expect(vm.staleFiles == [oldMovie])
        #expect(vm.selectedFiles.isEmpty)
        #expect(!vm.canTrash)

        vm.staleAge = .threeMonths
        #expect(vm.staleFiles == [oldMovie])

        vm.selectAll()
        #expect(vm.selectedBytes == 900_000_000)
    }

    @Test("Trashing removes files, drops solved groups and reports reclaimed space")
    func trash() async {
        let (vm, provider) = makeViewModel()
        await vm.scanNow()
        vm.requestTrash()
        #expect(vm.isConfirmingTrash)

        await vm.confirmTrash()

        #expect(Set(provider.trashedFiles.map(\.id)) == [copy1.id, copy2.id])
        #expect(vm.duplicateGroups.isEmpty)
        #expect(vm.selectedDuplicateIDs.isEmpty)
        #expect(vm.statusBannerMessage != nil)
    }

    @Test("Trash acts only on the current tab")
    func trashCurrentTabOnly() async {
        let (vm, provider) = makeViewModel()
        await vm.scanNow()
        vm.selectedTab = .staleFiles
        vm.toggle(oldMovie)
        vm.requestTrash()
        await vm.confirmTrash()

        #expect(provider.trashedFiles == [oldMovie])
        #expect(vm.duplicateGroups.count == 1)
        #expect(vm.staleFiles.isEmpty)
    }

    @Test("Choosing another folder and returning home")
    func rootSelection() {
        let (vm, _) = makeViewModel()
        #expect(vm.isShowingHome)
        vm.setRoot(URL(fileURLWithPath: "/Volumes/Backup"))
        #expect(!vm.isShowingHome)
        vm.resetToHome()
        #expect(vm.rootURL == home)
    }
}
