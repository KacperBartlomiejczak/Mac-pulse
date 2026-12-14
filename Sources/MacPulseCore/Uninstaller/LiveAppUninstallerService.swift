import AppKit
import Foundation

/// Lista aplikacji z /Applications i ~/Applications oraz wyszukiwanie ich resztek w ~/Library.
public struct LiveAppUninstallerService: AppUninstallerProvider {
    private let homeURL: URL
    private let applicationDirectories: [URL]

    public init(
        homeURL: URL = FileManager.default.homeDirectoryForCurrentUser,
        applicationDirectories: [URL]? = nil
    ) {
        self.homeURL = homeURL
        self.applicationDirectories = applicationDirectories ?? [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            homeURL.appendingPathComponent("Applications", isDirectory: true)
        ]
    }

    // MARK: - Listing

    public func listApps() async -> [InstalledApp] {
        let runningIDs = await MainActor.run {
            Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
        }
        let directories = applicationDirectories
        return await Task.detached(priority: .utility) {
            Self.scanApplications(in: directories, runningBundleIDs: runningIDs)
        }.value
    }

    static func scanApplications(in directories: [URL], runningBundleIDs: Set<String>) -> [InstalledApp] {
        let fileManager = FileManager.default
        var seen = Set<String>()
        var apps: [InstalledApp] = []

        func appendApp(at url: URL) {
            let path = url.standardizedFileURL.path
            guard seen.insert(path).inserted else { return }
            let bundle = Bundle(url: url)
            let info = bundle?.infoDictionary
            let bundleID = bundle?.bundleIdentifier
            let name = (info?["CFBundleDisplayName"] as? String)
                ?? (info?["CFBundleName"] as? String)
                ?? url.deletingPathExtension().lastPathComponent
            let version = info?["CFBundleShortVersionString"] as? String
            apps.append(
                InstalledApp(
                    name: name,
                    bundleID: bundleID,
                    version: version,
                    url: url,
                    isProtected: isProtected(bundleID: bundleID, url: url),
                    isRunning: bundleID.map { runningBundleIDs.contains($0) } ?? false
                )
            )
        }

        for directory in directories {
            guard let entries = try? fileManager.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for entry in entries {
                if entry.pathExtension == "app" {
                    appendApp(at: entry)
                } else if (try? entry.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                    // Jeden poziom w głąb (np. /Applications/Utilities, foldery producentów).
                    let nested = (try? fileManager.contentsOfDirectory(
                        at: entry,
                        includingPropertiesForKeys: nil,
                        options: [.skipsHiddenFiles]
                    )) ?? []
                    for item in nested where item.pathExtension == "app" {
                        appendApp(at: item)
                    }
                }
            }
        }

        return apps.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    static func isProtected(bundleID: String?, url: URL) -> Bool {
        if url.path.hasPrefix("/System/") { return true }
        guard let bundleID else { return false }
        if bundleID.lowercased().hasPrefix("com.apple.") { return true }
        if let own = Bundle.main.bundleIdentifier, own == bundleID { return true }
        return false
    }

    // MARK: - Leftovers

    public func findLeftovers(for app: InstalledApp) async -> AppLeftoverScan {
        let home = homeURL
        return await Task.detached(priority: .utility) {
            let appSize = Self.allocatedSize(of: app.url)
            let leftovers = Self.scanLeftovers(homeURL: home, bundleID: app.bundleID, appName: app.name)
            return AppLeftoverScan(appSizeBytes: appSize, leftovers: leftovers)
        }.value
    }

    static func scanLeftovers(homeURL: URL, bundleID: String?, appName: String) -> [AppLeftover] {
        let fileManager = FileManager.default
        var result: [AppLeftover] = []

        for location in LeftoverLocation.allCases {
            let directory = homeURL.appendingPathComponent(location.relativePath, isDirectory: true)
            guard let entries = try? fileManager.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: nil,
                options: []
            ) else { continue }

            for entry in entries where LeftoverMatcher.matches(
                entryName: entry.lastPathComponent,
                location: location,
                bundleID: bundleID,
                appName: appName
            ) {
                result.append(AppLeftover(url: entry, location: location, sizeBytes: allocatedSize(of: entry)))
            }
        }

        return result.sorted { $0.sizeBytes > $1.sizeBytes }
    }

    static func allocatedSize(of url: URL) -> UInt64 {
        let keys: Set<URLResourceKey> = [.isDirectoryKey, .totalFileAllocatedSizeKey, .fileAllocatedSizeKey]
        let values = try? url.resourceValues(forKeys: keys)
        guard values?.isDirectory == true else {
            return UInt64(values?.totalFileAllocatedSize ?? values?.fileAllocatedSize ?? 0)
        }

        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: Array(keys),
            options: [],
            errorHandler: { _, _ in true }
        ) else { return 0 }

        var total: UInt64 = 0
        for case let fileURL as URL in enumerator {
            guard let fileValues = try? fileURL.resourceValues(forKeys: keys),
                  fileValues.isDirectory != true else { continue }
            total += UInt64(fileValues.totalFileAllocatedSize ?? fileValues.fileAllocatedSize ?? 0)
        }
        return total
    }

    // MARK: - Uninstall

    public func uninstall(app: InstalledApp, leftovers: [AppLeftover]) async throws -> AppUninstallResult {
        guard !app.isProtected else { throw AppUninstallerError.protectedApp }

        let isRunning = await MainActor.run {
            guard let bundleID = app.bundleID else { return false }
            return !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty
        }
        guard !isRunning else { throw AppUninstallerError.appIsRunning }

        let appSize = await Task.detached(priority: .utility) { Self.allocatedSize(of: app.url) }.value

        // NSWorkspace.recycle sam poprosi o hasło administratora, jeśli aplikacja należy do roota.
        do {
            _ = try await NSWorkspace.shared.recycle([app.url])
        } catch {
            throw AppUninstallerError.trashFailed(error.localizedDescription)
        }

        var trashedIDs = Set<String>()
        var reclaimed = appSize
        var failed = 0
        for leftover in leftovers {
            do {
                try FileManager.default.trashItem(at: leftover.url, resultingItemURL: nil)
                trashedIDs.insert(leftover.id)
                reclaimed += leftover.sizeBytes
            } catch {
                failed += 1
            }
        }

        return AppUninstallResult(
            appTrashed: true,
            trashedLeftoverIDs: trashedIDs,
            reclaimedBytes: reclaimed,
            failedCount: failed
        )
    }
}
