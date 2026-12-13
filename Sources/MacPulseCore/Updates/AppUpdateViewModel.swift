import AppKit
import Foundation
import Observation

@MainActor
@Observable
public final class AppUpdateViewModel {
    public let currentVersion: SemanticVersion
    public private(set) var state: AppUpdateState = .idle

    private let provider: any AppUpdateProviding
    private let onOpenFile: @MainActor (URL) -> Void
    private let onRevealFile: @MainActor (URL) -> Void
    private let onOpenURL: @MainActor (URL) -> Void
    private var downloadTask: Task<Void, Never>?
    private var hasPerformedLaunchCheck = false

    public init(
        currentVersion: SemanticVersion = AppUpdateViewModel.detectBundleVersion(),
        provider: any AppUpdateProviding = GitHubReleaseUpdateService(),
        onOpenFile: @escaping @MainActor (URL) -> Void = { NSWorkspace.shared.open($0) },
        onRevealFile: @escaping @MainActor (URL) -> Void = { NSWorkspace.shared.activateFileViewerSelecting([$0]) },
        onOpenURL: @escaping @MainActor (URL) -> Void = { NSWorkspace.shared.open($0) }
    ) {
        self.currentVersion = currentVersion
        self.provider = provider
        self.onOpenFile = onOpenFile
        self.onRevealFile = onRevealFile
        self.onOpenURL = onOpenURL
    }

    public static func detectBundleVersion(bundle: Bundle = .main) -> SemanticVersion {
        if let raw = bundle.infoDictionary?["CFBundleShortVersionString"] as? String,
           let parsed = SemanticVersion(parsing: raw) {
            return parsed
        }
        return SemanticVersion(major: 1, minor: 0, patch: 1)
    }

    public func checkOnLaunchIfNeeded() async {
        guard !hasPerformedLaunchCheck else { return }
        hasPerformedLaunchCheck = true
        await checkForUpdates(silent: true)
    }

    public func checkForUpdates(silent: Bool = false) async {
        guard !state.isBusy else { return }
        if !silent {
            state = .checking
        }

        do {
            let latest = try await provider.fetchLatestRelease()
            if latest.version > currentVersion {
                state = .updateAvailable(latest)
            } else if !silent {
                state = .upToDate(currentVersion: currentVersion, checkedAt: Date())
            }
        } catch {
            if !silent {
                state = .failed(error.localizedDescription)
            }
        }
    }

    public func downloadUpdate(autoOpen: Bool = true) {
        guard let release = state.availableRelease else { return }
        guard release.hasDirectDownload else {
            onOpenURL(release.htmlURL)
            return
        }

        downloadTask?.cancel()
        let expectedTotal = release.dmgSizeBytes ?? 0
        state = .downloading(
            release: release,
            progress: 0,
            downloadedBytes: 0,
            totalBytes: expectedTotal
        )

        let provider = self.provider
        downloadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let fileURL = try await provider.downloadRelease(release) { [weak self] progress, downloaded, total in
                    Task { @MainActor [weak self] in
                        guard let self, case .downloading = self.state else { return }
                        self.state = .downloading(
                            release: release,
                            progress: progress,
                            downloadedBytes: downloaded,
                            totalBytes: total
                        )
                    }
                }
                guard !Task.isCancelled else { return }
                self.state = .readyToInstall(release: release, localFileURL: fileURL)
                self.downloadTask = nil
                if autoOpen {
                    self.onOpenFile(fileURL)
                }
            } catch is CancellationError {
                self.state = .updateAvailable(release)
                self.downloadTask = nil
            } catch {
                self.state = .failed(error.localizedDescription)
                self.downloadTask = nil
            }
        }
    }

    public func cancelDownload() {
        downloadTask?.cancel()
        downloadTask = nil
        if case .downloading(let release, _, _, _) = state {
            state = .updateAvailable(release)
        }
    }

    public func openDownloadedInstaller() {
        guard case .readyToInstall(_, let localURL) = state else { return }
        onOpenFile(localURL)
    }

    public func revealDownloadedInstaller() {
        guard case .readyToInstall(_, let localURL) = state else { return }
        onRevealFile(localURL)
    }

    public func openReleasePageOnGitHub() {
        if let release = state.availableRelease {
            onOpenURL(release.htmlURL)
        } else if let url = URL(string: "https://github.com/\(GitHubReleaseUpdateService.defaultOwner)/\(GitHubReleaseUpdateService.defaultRepo)/releases") {
            onOpenURL(url)
        }
    }
}
