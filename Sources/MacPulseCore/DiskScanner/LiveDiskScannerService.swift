import Foundation

public struct LiveDiskScannerService: DiskScannerProvider {
    public init() {}

    public func scan(
        directory: URL,
        minimumFileSizeBytes: UInt64,
        maxResults: Int = 250,
        onProgress: @escaping @Sendable (DiskScanProgress) -> Void
    ) async -> DiskScanResult {
        let rootURL = directory.standardizedFileURL

        return await Task.detached(priority: .utility) {
            Self.performScan(
                rootURL: rootURL,
                minimumFileSizeBytes: minimumFileSizeBytes,
                maxResults: max(1, maxResults),
                onProgress: onProgress
            )
        }.value
    }

    public func moveToTrash(url: URL) async throws -> URL? {
        let targetURL = url.standardizedFileURL
        return try await Task.detached(priority: .userInitiated) {
            var resultingURL: NSURL?
            try FileManager.default.trashItem(at: targetURL, resultingItemURL: &resultingURL)
            return resultingURL as URL?
        }.value
    }

    private static func performScan(
        rootURL: URL,
        minimumFileSizeBytes: UInt64,
        maxResults: Int,
        onProgress: @Sendable (DiskScanProgress) -> Void
    ) -> DiskScanResult {
        let resourceKeys: Set<URLResourceKey> = [
            .isRegularFileKey,
            .isDirectoryKey,
            .isSymbolicLinkKey,
            .totalFileAllocatedSizeKey,
            .fileAllocatedSizeKey,
            .fileSizeKey,
            .contentModificationDateKey
        ]

        var permissionDeniedCount = 0
        let fileManager = FileManager.default

        let enumerator = fileManager.enumerator(
            at: rootURL,
            includingPropertiesForKeys: Array(resourceKeys),
            options: [],
            errorHandler: { _, error in
                if Self.isPermissionError(error) {
                    permissionDeniedCount += 1
                }
                return true
            }
        )

        guard let enumerator else {
            let emptyProgress = DiskScanProgress(
                scannedFilesCount: 0,
                scannedDirectoriesCount: 0,
                totalScannedBytes: 0,
                permissionDeniedCount: permissionDeniedCount,
                currentPath: rootURL.path
            )
            onProgress(emptyProgress)
            return DiskScanResult(
                rootURL: rootURL,
                files: [],
                folders: [],
                progress: emptyProgress,
                wasCancelled: false
            )
        }

        let rootPath = rootURL.path
        var scannedFilesCount = 0
        var scannedDirectoriesCount = 0
        var totalScannedBytes: UInt64 = 0
        var matchedFiles: [DiskScanEntry] = []

        struct FolderAccumulator {
            var sizeBytes: UInt64 = 0
            var fileCount: Int = 0
            var modifiedDate: Date?
        }

        var folderStats: [String: FolderAccumulator] = [:]
        var lastProgressEmit = ContinuousClock.now
        var visitedSinceEmit = 0
        var wasCancelled = false

        for case let itemURL as URL in enumerator {
            if Task.isCancelled {
                wasCancelled = true
                break
            }

            let standardizedURL = itemURL.standardizedFileURL
            let values: URLResourceValues
            do {
                values = try standardizedURL.resourceValues(forKeys: resourceKeys)
            } catch {
                if Self.isPermissionError(error) {
                    permissionDeniedCount += 1
                }
                continue
            }

            if values.isSymbolicLink == true {
                continue
            }

            if values.isDirectory == true {
                scannedDirectoriesCount += 1
                let dirPath = standardizedURL.path
                if dirPath != rootPath {
                    var acc = folderStats[dirPath] ?? FolderAccumulator()
                    acc.modifiedDate = values.contentModificationDate
                    folderStats[dirPath] = acc
                }
            } else if values.isRegularFile == true {
                scannedFilesCount += 1
                let fileSize = Self.resolvedSizeBytes(from: values)
                totalScannedBytes &+= fileSize

                if fileSize >= minimumFileSizeBytes {
                    matchedFiles.append(
                        DiskScanEntry(
                            url: standardizedURL,
                            sizeBytes: fileSize,
                            kind: .file,
                            modifiedDate: values.contentModificationDate
                        )
                    )
                }

                // Accumulate size into ancestor directories inside rootURL
                var currentDir = standardizedURL.deletingLastPathComponent().standardizedFileURL
                while currentDir.path != rootPath && currentDir.path.hasPrefix(rootPath) {
                    var acc = folderStats[currentDir.path] ?? FolderAccumulator()
                    acc.sizeBytes &+= fileSize
                    acc.fileCount += 1
                    folderStats[currentDir.path] = acc

                    let parent = currentDir.deletingLastPathComponent().standardizedFileURL
                    if parent.path == currentDir.path {
                        break
                    }
                    currentDir = parent
                }
            }

            visitedSinceEmit += 1
            if visitedSinceEmit >= 200 {
                let now = ContinuousClock.now
                if now - lastProgressEmit >= .milliseconds(80) {
                    lastProgressEmit = now
                    visitedSinceEmit = 0
                    onProgress(
                        DiskScanProgress(
                            scannedFilesCount: scannedFilesCount,
                            scannedDirectoriesCount: scannedDirectoriesCount,
                            totalScannedBytes: totalScannedBytes,
                            permissionDeniedCount: permissionDeniedCount,
                            currentPath: standardizedURL.path
                        )
                    )
                }
            }
        }

        let sortedFiles = matchedFiles
            .sorted { lhs, rhs in
                if lhs.sizeBytes != rhs.sizeBytes {
                    return lhs.sizeBytes > rhs.sizeBytes
                }
                return lhs.path < rhs.path
            }
            .prefix(maxResults)

        let sortedFolders = folderStats
            .compactMap { path, acc -> DiskScanEntry? in
                guard acc.sizeBytes >= minimumFileSizeBytes else { return nil }
                return DiskScanEntry(
                    url: URL(fileURLWithPath: path, isDirectory: true),
                    sizeBytes: acc.sizeBytes,
                    kind: .folder,
                    category: .other,
                    modifiedDate: acc.modifiedDate,
                    itemCount: acc.fileCount
                )
            }
            .sorted { lhs, rhs in
                if lhs.sizeBytes != rhs.sizeBytes {
                    return lhs.sizeBytes > rhs.sizeBytes
                }
                return lhs.path < rhs.path
            }
            .prefix(maxResults)

        let finalProgress = DiskScanProgress(
            scannedFilesCount: scannedFilesCount,
            scannedDirectoriesCount: scannedDirectoriesCount,
            totalScannedBytes: totalScannedBytes,
            permissionDeniedCount: permissionDeniedCount,
            currentPath: rootPath
        )
        onProgress(finalProgress)

        return DiskScanResult(
            rootURL: rootURL,
            files: Array(sortedFiles),
            folders: Array(sortedFolders),
            progress: finalProgress,
            completedAt: Date(),
            wasCancelled: wasCancelled
        )
    }

    private static func resolvedSizeBytes(from values: URLResourceValues) -> UInt64 {
        let allocated = values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0
        let logical = values.fileSize ?? 0
        let resolved = allocated > 0 ? allocated : logical
        return UInt64(max(0, resolved))
    }

    private static func isPermissionError(_ error: Error) -> Bool {
        let nsError = error as NSError
        if nsError.domain == NSCocoaErrorDomain && nsError.code == CocoaError.fileReadNoPermission.rawValue {
            return true
        }
        if nsError.domain == NSPOSIXErrorDomain && (nsError.code == Int(EACCES) || nsError.code == Int(EPERM)) {
            return true
        }
        return false
    }
}
