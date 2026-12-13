import Foundation

public struct LiveDiskScannerService: DiskScannerProvider {
    private struct FolderAccumulator {
        var sizeBytes: UInt64 = 0
        var fileCount: Int = 0
        var modifiedDate: Date?
        var childDirectories: Set<String> = []
        var directFiles: [DiskScanEntry] = []
        var overflowFilesBytes: UInt64 = 0
        var overflowFilesCount: Int = 0

        mutating func appendDirectFile(_ entry: DiskScanEntry, maxRetained: Int = 40) {
            directFiles.append(entry)
            if directFiles.count >= maxRetained * 2 {
                directFiles.sort { lhs, rhs in
                    if lhs.sizeBytes != rhs.sizeBytes {
                        return lhs.sizeBytes > rhs.sizeBytes
                    }
                    return lhs.path < rhs.path
                }
                let evicted = directFiles[maxRetained...]
                for item in evicted {
                    overflowFilesBytes &+= item.sizeBytes
                    overflowFilesCount += 1
                }
                directFiles.removeSubrange(maxRetained...)
            }
        }
    }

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

        var folderStats: [String: FolderAccumulator] = [
            rootPath: FolderAccumulator()
        ]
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
                if dirPath != rootPath && Self.isPath(dirPath, insideRoot: rootPath) {
                    var acc = folderStats[dirPath] ?? FolderAccumulator()
                    acc.modifiedDate = values.contentModificationDate
                    folderStats[dirPath] = acc

                    let parentPath = standardizedURL.deletingLastPathComponent().standardizedFileURL.path
                    if Self.isPath(parentPath, insideRoot: rootPath) {
                        var parentAcc = folderStats[parentPath] ?? FolderAccumulator()
                        parentAcc.childDirectories.insert(dirPath)
                        folderStats[parentPath] = parentAcc
                    }
                }
            } else if values.isRegularFile == true {
                scannedFilesCount += 1
                let fileSize = Self.resolvedSizeBytes(from: values)
                totalScannedBytes &+= fileSize

                let fileEntry = DiskScanEntry(
                    url: standardizedURL,
                    sizeBytes: fileSize,
                    kind: .file,
                    modifiedDate: values.contentModificationDate
                )

                if fileSize >= minimumFileSizeBytes {
                    matchedFiles.append(fileEntry)
                }

                // Register direct file in its immediate parent directory for treemap view
                let immediateParent = standardizedURL.deletingLastPathComponent().standardizedFileURL
                if fileSize > 0 && Self.isPath(immediateParent.path, insideRoot: rootPath) {
                    var parentAcc = folderStats[immediateParent.path] ?? FolderAccumulator()
                    parentAcc.appendDirectFile(fileEntry)
                    folderStats[immediateParent.path] = parentAcc
                }

                // Accumulate size into ancestor directories up to and including rootURL
                var currentDir = immediateParent
                var previousChildDirPath: String?
                while Self.isPath(currentDir.path, insideRoot: rootPath) {
                    var acc = folderStats[currentDir.path] ?? FolderAccumulator()
                    acc.sizeBytes &+= fileSize
                    acc.fileCount += 1
                    if let childPath = previousChildDirPath {
                        acc.childDirectories.insert(childPath)
                    }
                    folderStats[currentDir.path] = acc

                    if currentDir.path == rootPath {
                        break
                    }

                    previousChildDirPath = currentDir.path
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
                guard path != rootPath, acc.sizeBytes >= minimumFileSizeBytes else { return nil }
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

        let rootNode = Self.buildTreemapNode(
            forPath: rootPath,
            folderStats: folderStats,
            depth: 0,
            maxDepth: 24
        )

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
            rootNode: rootNode,
            progress: finalProgress,
            completedAt: Date(),
            wasCancelled: wasCancelled
        )
    }

    private static func isPath(_ path: String, insideRoot rootPath: String) -> Bool {
        if rootPath == "/" {
            return path.hasPrefix("/")
        }
        return path == rootPath || path.hasPrefix(rootPath + "/")
    }

    private static func buildTreemapNode(
        forPath path: String,
        folderStats: [String: FolderAccumulator],
        depth: Int,
        maxDepth: Int
    ) -> DiskTreemapNode? {
        guard let acc = folderStats[path] else { return nil }
        guard depth == 0 || acc.sizeBytes > 0 else { return nil }

        var children: [DiskTreemapNode] = []

        if depth < maxDepth {
            for childDirPath in acc.childDirectories {
                if let childNode = buildTreemapNode(
                    forPath: childDirPath,
                    folderStats: folderStats,
                    depth: depth + 1,
                    maxDepth: maxDepth
                ) {
                    children.append(childNode)
                }
            }

            let sortedDirectFiles = acc.directFiles.sorted { lhs, rhs in
                if lhs.sizeBytes != rhs.sizeBytes {
                    return lhs.sizeBytes > rhs.sizeBytes
                }
                return lhs.path < rhs.path
            }

            let retainedLimit = 40
            var extraBytes = acc.overflowFilesBytes
            var extraCount = acc.overflowFilesCount

            for (idx, file) in sortedDirectFiles.enumerated() where file.sizeBytes > 0 {
                if idx < retainedLimit {
                    children.append(
                        DiskTreemapNode(
                            url: file.url,
                            name: file.name,
                            sizeBytes: file.sizeBytes,
                            kind: .file,
                            category: file.category,
                            itemCount: 1,
                            modifiedDate: file.modifiedDate
                        )
                    )
                } else {
                    extraBytes &+= file.sizeBytes
                    extraCount += 1
                }
            }

            if extraBytes > 0 && extraCount > 0 {
                let parentURL = URL(fileURLWithPath: path, isDirectory: true)
                children.append(
                    DiskTreemapNode(
                        id: "\(path)::__other_files__",
                        url: parentURL,
                        name: L10n.text("Pozostałe pliki (\(extraCount))", en: "Other files (\(extraCount))"),
                        sizeBytes: extraBytes,
                        kind: .file,
                        category: .other,
                        itemCount: extraCount,
                        children: [],
                        isAggregatedOther: true
                    )
                )
            }

            children.sort { lhs, rhs in
                if lhs.sizeBytes != rhs.sizeBytes {
                    return lhs.sizeBytes > rhs.sizeBytes
                }
                return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
            }
        }

        return DiskTreemapNode(
            url: URL(fileURLWithPath: path, isDirectory: true),
            sizeBytes: acc.sizeBytes,
            kind: .folder,
            category: .other,
            itemCount: acc.fileCount,
            modifiedDate: acc.modifiedDate,
            children: children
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
