import Foundation

public struct LiveJunkCleanerService: JunkCleanerProvider {
    private let homeDirectory: URL

    public init(homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.homeDirectory = homeDirectory.standardizedFileURL
    }

    public func scan(onProgress: @escaping @Sendable (String) -> Void) async -> JunkScanSummary {
        let home = homeDirectory
        return await Task.detached(priority: .utility) {
            Self.performScan(homeDirectory: home, onProgress: onProgress)
        }.value
    }

    public func moveToTrash(items: [JunkItem]) async -> JunkCleanupResult {
        await Task.detached(priority: .userInitiated) {
            let fileManager = FileManager.default
            var cleanedIDs = Set<String>()
            var reclaimedBytes: UInt64 = 0
            var failedCount = 0

            for item in items {
                do {
                    var resultingURL: NSURL?
                    try fileManager.trashItem(at: item.url, resultingItemURL: &resultingURL)
                    cleanedIDs.insert(item.id)
                    reclaimedBytes &+= item.sizeBytes
                } catch {
                    failedCount += 1
                }
            }

            return JunkCleanupResult(
                cleanedItemIDs: cleanedIDs,
                reclaimedBytes: reclaimedBytes,
                failedCount: failedCount
            )
        }.value
    }

    // MARK: - Private Scan Implementation

    private struct TargetSpec {
        let category: JunkCategory
        let relativePath: String
        let displayName: String?
        let expandDirectChildren: Bool
        let allowedExtensions: Set<String>?
    }

    private static let excludedUserCacheNames: Set<String> = [
        "CloudKit",
        "com.apple.nsurlsessiond",
        "com.apple.bird",
        "FamilyCircle"
    ]

    private static func performScan(
        homeDirectory: URL,
        onProgress: @Sendable (String) -> Void
    ) -> JunkScanSummary {
        let specs: [TargetSpec] = [
            // Developer caches (claimed before ~/Library/Caches so there is no double-counting)
            TargetSpec(
                category: .developerCaches,
                relativePath: "Library/Developer/Xcode/DerivedData",
                displayName: nil,
                expandDirectChildren: true,
                allowedExtensions: nil
            ),
            TargetSpec(
                category: .developerCaches,
                relativePath: "Library/Caches/org.swift.swiftpm",
                displayName: "Swift Package Manager Cache",
                expandDirectChildren: false,
                allowedExtensions: nil
            ),
            TargetSpec(
                category: .developerCaches,
                relativePath: "Library/Developer/CoreSimulator/Caches",
                displayName: "CoreSimulator Caches",
                expandDirectChildren: false,
                allowedExtensions: nil
            ),
            // Package manager caches
            TargetSpec(
                category: .packageManagers,
                relativePath: "Library/Caches/Homebrew",
                displayName: "Homebrew Cache",
                expandDirectChildren: false,
                allowedExtensions: nil
            ),
            TargetSpec(
                category: .packageManagers,
                relativePath: ".npm/_cacache",
                displayName: "npm Cache",
                expandDirectChildren: false,
                allowedExtensions: nil
            ),
            TargetSpec(
                category: .packageManagers,
                relativePath: "Library/pnpm/store",
                displayName: "pnpm Store Cache",
                expandDirectChildren: false,
                allowedExtensions: nil
            ),
            TargetSpec(
                category: .packageManagers,
                relativePath: "Library/Caches/Yarn",
                displayName: "Yarn Cache",
                expandDirectChildren: false,
                allowedExtensions: nil
            ),
            TargetSpec(
                category: .packageManagers,
                relativePath: "Library/Caches/pip",
                displayName: "pip Cache",
                expandDirectChildren: false,
                allowedExtensions: nil
            ),
            TargetSpec(
                category: .packageManagers,
                relativePath: "Library/Caches/CocoaPods",
                displayName: "CocoaPods Cache",
                expandDirectChildren: false,
                allowedExtensions: nil
            ),
            // User application caches
            TargetSpec(
                category: .userCaches,
                relativePath: "Library/Caches",
                displayName: nil,
                expandDirectChildren: true,
                allowedExtensions: nil
            ),
            // User logs
            TargetSpec(
                category: .userLogs,
                relativePath: "Library/Logs",
                displayName: nil,
                expandDirectChildren: true,
                allowedExtensions: nil
            ),
            // Downloaded installers
            TargetSpec(
                category: .installers,
                relativePath: "Downloads",
                displayName: nil,
                expandDirectChildren: true,
                allowedExtensions: ["dmg", "pkg"]
            )
        ]

        let fileManager = FileManager.default
        var claimedPaths = Set<String>()
        var foundItems: [JunkItem] = []
        var scannedLocationsCount = 0
        var permissionDeniedCount = 0
        var wasCancelled = false

        for spec in specs {
            if Task.isCancelled {
                wasCancelled = true
                break
            }

            let targetURL = homeDirectory.appendingPathComponent(spec.relativePath).standardizedFileURL
            guard fileManager.fileExists(atPath: targetURL.path) else {
                continue
            }

            scannedLocationsCount += 1
            onProgress(spec.category.title)

            if spec.expandDirectChildren {
                let childURLs: [URL]
                do {
                    childURLs = try fileManager.contentsOfDirectory(
                        at: targetURL,
                        includingPropertiesForKeys: [
                            .isDirectoryKey,
                            .isRegularFileKey,
                            .isSymbolicLinkKey,
                            .totalFileAllocatedSizeKey,
                            .fileAllocatedSizeKey,
                            .fileSizeKey,
                            .contentModificationDateKey
                        ],
                        options: [.skipsHiddenFiles]
                    )
                } catch {
                    if isPermissionError(error) {
                        permissionDeniedCount += 1
                    }
                    continue
                }

                for childURL in childURLs {
                    if Task.isCancelled {
                        wasCancelled = true
                        break
                    }

                    let standardizedChild = childURL.standardizedFileURL
                    if claimedPaths.contains(standardizedChild.path) {
                        continue
                    }

                    if spec.category == .userCaches && excludedUserCacheNames.contains(standardizedChild.lastPathComponent) {
                        continue
                    }

                    if let allowedExtensions = spec.allowedExtensions {
                        let ext = standardizedChild.pathExtension.lowercased()
                        guard allowedExtensions.contains(ext) else { continue }
                    }

                    let stats = measureItem(at: standardizedChild, fileManager: fileManager)
                    permissionDeniedCount += stats.permissionDeniedCount

                    guard stats.sizeBytes > 0 else { continue }

                    claimedPaths.insert(standardizedChild.path)
                    foundItems.append(
                        JunkItem(
                            url: standardizedChild,
                            category: spec.category,
                            sizeBytes: stats.sizeBytes,
                            itemCount: stats.itemCount,
                            modifiedDate: stats.modifiedDate
                        )
                    )
                }
            } else {
                if claimedPaths.contains(targetURL.path) {
                    continue
                }

                let stats = measureItem(at: targetURL, fileManager: fileManager)
                permissionDeniedCount += stats.permissionDeniedCount

                guard stats.sizeBytes > 0 else { continue }

                claimedPaths.insert(targetURL.path)
                foundItems.append(
                    JunkItem(
                        url: targetURL,
                        name: spec.displayName,
                        category: spec.category,
                        sizeBytes: stats.sizeBytes,
                        itemCount: stats.itemCount,
                        modifiedDate: stats.modifiedDate
                    )
                )
            }
        }

        let sortedItems = foundItems.sorted { lhs, rhs in
            if lhs.sizeBytes != rhs.sizeBytes {
                return lhs.sizeBytes > rhs.sizeBytes
            }
            return lhs.path < rhs.path
        }

        return JunkScanSummary(
            items: sortedItems,
            scannedLocationsCount: scannedLocationsCount,
            permissionDeniedCount: permissionDeniedCount,
            completedAt: Date(),
            wasCancelled: wasCancelled
        )
    }

    private static func measureItem(
        at url: URL,
        fileManager: FileManager
    ) -> (sizeBytes: UInt64, itemCount: Int, modifiedDate: Date?, permissionDeniedCount: Int) {
        let keys: Set<URLResourceKey> = [
            .isRegularFileKey,
            .isDirectoryKey,
            .isSymbolicLinkKey,
            .totalFileAllocatedSizeKey,
            .fileAllocatedSizeKey,
            .fileSizeKey,
            .contentModificationDateKey
        ]

        guard let values = try? url.resourceValues(forKeys: keys) else {
            return (0, 0, nil, 0)
        }

        if values.isSymbolicLink == true {
            return (0, 0, nil, 0)
        }

        if values.isRegularFile == true {
            return (resolvedSizeBytes(from: values), 1, values.contentModificationDate, 0)
        }

        guard values.isDirectory == true else {
            return (0, 0, nil, 0)
        }

        var totalBytes: UInt64 = 0
        var fileCount = 0
        var permissionDenied = 0

        let enumerator = fileManager.enumerator(
            at: url,
            includingPropertiesForKeys: Array(keys),
            options: [],
            errorHandler: { _, error in
                if isPermissionError(error) {
                    permissionDenied += 1
                }
                return true
            }
        )

        if let enumerator {
            for case let childURL as URL in enumerator {
                if Task.isCancelled {
                    break
                }
                guard let childValues = try? childURL.resourceValues(forKeys: keys) else {
                    continue
                }
                if childValues.isSymbolicLink == true {
                    continue
                }
                if childValues.isRegularFile == true {
                    totalBytes &+= resolvedSizeBytes(from: childValues)
                    fileCount += 1
                }
            }
        }

        return (totalBytes, max(1, fileCount), values.contentModificationDate, permissionDenied)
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
