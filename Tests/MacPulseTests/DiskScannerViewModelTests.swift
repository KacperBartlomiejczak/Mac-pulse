import Foundation
import MacPulseCore
import Testing

private struct MockTrashError: Error {}

private final class MockDiskScannerProvider: DiskScannerProvider, @unchecked Sendable {
    var resultToReturn: DiskScanResult
    var shouldFailTrash = false
    private(set) var trashedURLs: [URL] = []

    init(result: DiskScanResult) {
        self.resultToReturn = result
    }

    func scan(
        directory: URL,
        minimumFileSizeBytes: UInt64,
        maxResults: Int,
        onProgress: @escaping @Sendable (DiskScanProgress) -> Void
    ) async -> DiskScanResult {
        onProgress(resultToReturn.progress)
        return resultToReturn
    }

    func moveToTrash(url: URL) async throws -> URL? {
        if shouldFailTrash {
            throw MockTrashError()
        }
        trashedURLs.append(url)
        return URL(fileURLWithPath: "/Users/test/.Trash/\(url.lastPathComponent)")
    }
}

@Suite("DiskScannerViewModel")
@MainActor
struct DiskScannerViewModelTests {
    private func makeFixtureResult() -> DiskScanResult {
        let root = URL(fileURLWithPath: "/Users/test", isDirectory: true)
        let now = Date(timeIntervalSince1970: 1_750_000_000)

        let files = [
            DiskScanEntry(
                url: root.appendingPathComponent("Movies/cyberpunk.mp4"),
                sizeBytes: 2_147_483_648, // 2 GB
                kind: .file,
                category: .video,
                modifiedDate: now.addingTimeInterval(-3600)
            ),
            DiskScanEntry(
                url: root.appendingPathComponent("Downloads/Xcode.dmg"),
                sizeBytes: 536_870_912, // 512 MB
                kind: .file,
                category: .diskImage,
                modifiedDate: now
            ),
            DiskScanEntry(
                url: root.appendingPathComponent("Backups/archive.zip"),
                sizeBytes: 104_857_600, // 100 MB
                kind: .file,
                category: .archive,
                modifiedDate: now.addingTimeInterval(-86_400)
            )
        ]

        let folders = [
            DiskScanEntry(
                url: root.appendingPathComponent("Movies", isDirectory: true),
                sizeBytes: 2_147_483_648,
                kind: .folder,
                modifiedDate: now.addingTimeInterval(-3600),
                itemCount: 1
            ),
            DiskScanEntry(
                url: root.appendingPathComponent("Downloads", isDirectory: true),
                sizeBytes: 536_870_912,
                kind: .folder,
                modifiedDate: now,
                itemCount: 1
            )
        ]

        let moviesNode = DiskTreemapNode(
            url: root.appendingPathComponent("Movies", isDirectory: true),
            sizeBytes: 2_147_483_648,
            kind: .folder,
            itemCount: 1,
            modifiedDate: now.addingTimeInterval(-3600),
            children: [
                DiskTreemapNode(
                    url: root.appendingPathComponent("Movies/cyberpunk.mp4"),
                    sizeBytes: 2_147_483_648,
                    kind: .file,
                    category: .video,
                    modifiedDate: now.addingTimeInterval(-3600)
                )
            ]
        )

        let downloadsNode = DiskTreemapNode(
            url: root.appendingPathComponent("Downloads", isDirectory: true),
            sizeBytes: 536_870_912,
            kind: .folder,
            itemCount: 1,
            modifiedDate: now,
            children: [
                DiskTreemapNode(
                    url: root.appendingPathComponent("Downloads/Xcode.dmg"),
                    sizeBytes: 536_870_912,
                    kind: .file,
                    category: .diskImage,
                    modifiedDate: now
                )
            ]
        )

        let rootNode = DiskTreemapNode(
            url: root,
            sizeBytes: 2_684_354_560,
            kind: .folder,
            itemCount: 2,
            children: [moviesNode, downloadsNode]
        )

        let progress = DiskScanProgress(
            scannedFilesCount: 120,
            scannedDirectoriesCount: 14,
            totalScannedBytes: 3_000_000_000,
            permissionDeniedCount: 2,
            currentPath: root.path
        )

        return DiskScanResult(
            rootURL: root,
            files: files,
            folders: folders,
            rootNode: rootNode,
            progress: progress,
            completedAt: now,
            wasCancelled: false
        )
    }

    @Test("Scans and computes summary KPIs and filtering by category and search")
    func scansAndFilters() async throws {
        let provider = MockDiskScannerProvider(result: makeFixtureResult())
        let viewModel = DiskScannerViewModel(
            scannerProvider: provider,
            initialDirectory: URL(fileURLWithPath: "/Users/test", isDirectory: true)
        )

        #expect(viewModel.hasScanned == false)

        await viewModel.scanNow()

        #expect(viewModel.hasScanned == true)
        #expect(viewModel.isScanning == false)
        #expect(viewModel.filteredItems.count == 3)
        #expect(viewModel.largestItem?.name == "cyberpunk.mp4")
        #expect(viewModel.largestItemSize == 2_147_483_648)
        #expect(viewModel.progress.permissionDeniedCount == 2)

        viewModel.selectedCategory = .video
        #expect(viewModel.filteredItems.map(\.name) == ["cyberpunk.mp4"])

        viewModel.selectedCategory = .all
        viewModel.searchText = "downloads"
        #expect(viewModel.filteredItems.map(\.name) == ["Xcode.dmg"])

        viewModel.searchText = ""
        viewModel.itemKind = .folder
        #expect(viewModel.filteredItems.map(\.name) == ["Movies", "Downloads"])
    }

    @Test("Sorts by size, name, and modified date with direction toggle")
    func sortsEntries() async {
        let provider = MockDiskScannerProvider(result: makeFixtureResult())
        let viewModel = DiskScannerViewModel(scannerProvider: provider)
        await viewModel.scanNow()

        #expect(viewModel.filteredItems.map(\.name) == ["cyberpunk.mp4", "Xcode.dmg", "archive.zip"])

        viewModel.toggleSort(for: .size)
        #expect(viewModel.filteredItems.map(\.name) == ["archive.zip", "Xcode.dmg", "cyberpunk.mp4"])

        viewModel.toggleSort(for: .name)
        #expect(viewModel.filteredItems.map(\.name) == ["archive.zip", "cyberpunk.mp4", "Xcode.dmg"])

        viewModel.toggleSort(for: .modifiedDate)
        #expect(viewModel.filteredItems.map(\.name) == ["Xcode.dmg", "cyberpunk.mp4", "archive.zip"])
    }

    @Test("Moves item to Trash on confirmation and tracks reclaimed bytes")
    func movesItemToTrash() async throws {
        let provider = MockDiskScannerProvider(result: makeFixtureResult())
        let viewModel = DiskScannerViewModel(scannerProvider: provider)
        await viewModel.scanNow()

        let target = try #require(viewModel.files.first)
        viewModel.requestMoveToTrash(entry: target)
        #expect(viewModel.pendingTrashEntry?.id == target.id)

        await viewModel.confirmMoveToTrash()

        #expect(viewModel.pendingTrashEntry == nil)
        #expect(provider.trashedURLs == [target.url])
        #expect(viewModel.files.count == 2)
        #expect(viewModel.reclaimedBytesSession == target.sizeBytes)
        let message = viewModel.statusBannerMessage ?? ""
        #expect(message.contains("Kosza") || message.contains("Trash"))
    }

    @Test("Shows error banner and preserves entry when moveToTrash fails")
    func handlesTrashFailure() async throws {
        let provider = MockDiskScannerProvider(result: makeFixtureResult())
        provider.shouldFailTrash = true
        let viewModel = DiskScannerViewModel(scannerProvider: provider)
        await viewModel.scanNow()

        let target = try #require(viewModel.files.first)
        viewModel.requestMoveToTrash(entry: target)
        await viewModel.confirmMoveToTrash()

        #expect(viewModel.files.count == 3)
        #expect(viewModel.reclaimedBytesSession == 0)
        let message = viewModel.statusBannerMessage ?? ""
        #expect(message.contains("Nie udało się") || message.contains("Could not move"))
    }

    @Test("Navigates treemap hierarchy with breadcrumbs and updates tree after moving item to Trash")
    func navigatesTreemapAndUpdatesOnTrash() async throws {
        let provider = MockDiskScannerProvider(result: makeFixtureResult())
        let viewModel = DiskScannerViewModel(
            scannerProvider: provider,
            initialDirectory: URL(fileURLWithPath: "/Users/test", isDirectory: true)
        )
        await viewModel.scanNow()

        viewModel.viewMode = .treemap
        #expect(viewModel.treemapBreadcrumbs.count == 1)
        #expect(viewModel.canNavigateTreemapUp == false)
        #expect(viewModel.treemapDisplayChildren.map(\.name) == ["Movies", "Downloads"])

        let moviesNode = try #require(viewModel.treemapDisplayChildren.first)
        viewModel.drillIntoTreemap(node: moviesNode)

        #expect(viewModel.treemapBreadcrumbs.map(\.name) == ["test", "Movies"])
        #expect(viewModel.canNavigateTreemapUp == true)
        #expect(viewModel.treemapDisplayChildren.map(\.name) == ["cyberpunk.mp4"])

        // Search filters treemap children
        viewModel.searchText = "nonexistent"
        #expect(viewModel.treemapDisplayChildren.isEmpty)
        viewModel.searchText = ""

        // Move cyberpunk.mp4 to Trash and verify treemap updates
        let videoNode = try #require(viewModel.treemapDisplayChildren.first)
        viewModel.requestMoveToTrash(node: videoNode)
        await viewModel.confirmMoveToTrash()

        #expect(viewModel.currentTreemapNode?.children.isEmpty == true)
        #expect(viewModel.rootNode?.sizeBytes == 536_870_912)

        viewModel.navigateTreemapUp()
        #expect(viewModel.treemapBreadcrumbs.count == 1)
        #expect(viewModel.canNavigateTreemapUp == false)
    }
}
