import CoreServices
import Foundation

/// Przechodzi po wskazanym folderze (domyślnie katalog domowy bez ~/Library),
/// zbiera pliki i szuka wśród nich duplikatów oraz dużych, dawno nieotwieranych plików.
public struct LiveDuplicateFinderService: DuplicateFinderProvider {
    private let homeURL: URL

    public init(homeURL: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.homeURL = homeURL
    }

    // MARK: - Scan

    public func scan(
        root: URL,
        minimumSize: UInt64,
        largeFileMinimumSize: UInt64,
        progress: @escaping @Sendable (DuplicateScanProgress) -> Void
    ) async throws -> DuplicateScanResult {
        let excluded = Self.excludedDirectories(homeURL: homeURL)
        let task = Task.detached(priority: .utility) {
            try Self.performScan(
                root: root,
                excludedDirectories: excluded,
                minimumSize: minimumSize,
                largeFileMinimumSize: largeFileMinimumSize,
                progress: progress
            )
        }
        return try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            task.cancel()
        }
    }

    static func excludedDirectories(homeURL: URL) -> Set<String> {
        [
            homeURL.appendingPathComponent("Library", isDirectory: true).standardizedFileURL.path,
            homeURL.appendingPathComponent(".Trash", isDirectory: true).standardizedFileURL.path
        ]
    }

    static func performScan(
        root: URL,
        excludedDirectories: Set<String>,
        minimumSize: UInt64,
        largeFileMinimumSize: UInt64,
        progress: @Sendable (DuplicateScanProgress) -> Void
    ) throws -> DuplicateScanResult {
        var state = DuplicateScanProgress(phase: .enumerating)
        progress(state)

        let files = try collectFiles(
            root: root,
            excludedDirectories: excludedDirectories,
            minimumSize: minimumSize
        ) { found in
            state.filesFound = found
            progress(state)
        }
        state.filesFound = files.count
        state.phase = .hashing
        progress(state)

        let groups = try DuplicateFinder.findDuplicates(
            in: files,
            isCancelled: { Task.isCancelled }
        ) { hashed, total in
            state.filesHashed = hashed
            state.filesToHash = total
            progress(state)
        }

        // Data ostatniego otwarcia ze Spotlight tylko dla dużych plików — to kosztowne zapytanie.
        let largeFiles = files
            .filter { $0.sizeBytes >= largeFileMinimumSize }
            .map { file in
                ScannedFile(
                    url: file.url,
                    sizeBytes: file.sizeBytes,
                    creationDate: file.creationDate,
                    modificationDate: file.modificationDate,
                    lastUsedDate: spotlightLastUsedDate(of: file.url)
                )
            }

        return DuplicateScanResult(
            rootURL: root.standardizedFileURL,
            scannedFileCount: files.count,
            duplicateGroups: groups,
            largeFiles: largeFiles
        )
    }

    private static let resourceKeys: Set<URLResourceKey> = [
        .isRegularFileKey,
        .isSymbolicLinkKey,
        .fileSizeKey,
        .creationDateKey,
        .contentModificationDateKey,
        .isUbiquitousItemKey,
        .ubiquitousItemDownloadingStatusKey
    ]

    static func collectFiles(
        root: URL,
        excludedDirectories: Set<String>,
        minimumSize: UInt64,
        onProgress: (Int) -> Void = { _ in }
    ) throws -> [ScannedFile] {
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: Array(resourceKeys),
            // Pakiety (.app, .photoslibrary, .bundle) traktujemy jak całość — nie grzebiemy w środku.
            options: [.skipsHiddenFiles, .skipsPackageDescendants],
            errorHandler: { _, _ in true }
        ) else { return [] }

        var files: [ScannedFile] = []
        var visited = 0

        for case let url as URL in enumerator {
            visited += 1
            if visited % 500 == 0 {
                if Task.isCancelled { throw CancellationError() }
                onProgress(files.count)
            }

            if excludedDirectories.contains(url.standardizedFileURL.path) {
                enumerator.skipDescendants()
                continue
            }

            guard let values = try? url.resourceValues(forKeys: resourceKeys),
                  values.isRegularFile == true,
                  values.isSymbolicLink != true else { continue }

            // Pliki iCloud, które nie są pobrane — czytanie wymusiłoby ich ściągnięcie.
            if values.isUbiquitousItem == true,
               values.ubiquitousItemDownloadingStatus != .current {
                continue
            }

            let size = UInt64(max(values.fileSize ?? 0, 0))
            guard size >= minimumSize else { continue }

            files.append(
                ScannedFile(
                    url: url,
                    sizeBytes: size,
                    creationDate: values.creationDate,
                    modificationDate: values.contentModificationDate
                )
            )
        }

        return files
    }

    static func spotlightLastUsedDate(of url: URL) -> Date? {
        guard let item = MDItemCreateWithURL(kCFAllocatorDefault, url as CFURL) else { return nil }
        return MDItemCopyAttribute(item, kMDItemLastUsedDate) as? Date
    }

    // MARK: - Trash

    public func moveToTrash(_ files: [ScannedFile]) async -> DuplicateTrashResult {
        await Task.detached(priority: .utility) {
            var trashed = Set<String>()
            var reclaimed: UInt64 = 0
            var failed = 0
            for file in files {
                do {
                    try FileManager.default.trashItem(at: file.url, resultingItemURL: nil)
                    trashed.insert(file.id)
                    reclaimed += file.sizeBytes
                } catch {
                    failed += 1
                }
            }
            return DuplicateTrashResult(trashedFileIDs: trashed, reclaimedBytes: reclaimed, failedCount: failed)
        }.value
    }
}
