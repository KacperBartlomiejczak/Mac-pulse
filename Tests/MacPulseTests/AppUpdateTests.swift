import Foundation
import MacPulseCore
import Testing

private struct MockUpdateProvider: AppUpdateProviding {
    enum Behavior: Sendable {
        case release(AppReleaseInfo)
        case failure(Error)
    }

    let fetchBehavior: Behavior
    let downloadResultURL: URL?

    func fetchLatestRelease() async throws -> AppReleaseInfo {
        switch fetchBehavior {
        case .release(let info):
            return info
        case .failure(let error):
            throw error
        }
    }

    func downloadRelease(
        _ release: AppReleaseInfo,
        onProgress: @escaping @Sendable (Double, Int64, Int64) -> Void
    ) async throws -> URL {
        onProgress(0.5, 5_000_000, 10_000_000)
        onProgress(1.0, 10_000_000, 10_000_000)
        guard let url = downloadResultURL else {
            throw GitHubUpdateError.missingDownloadAsset
        }
        return url
    }
}

@Suite("GitHub App Updater")
struct AppUpdateTests {
    @Test("Parses and compares semantic versions accurately")
    func semanticVersionParsingAndComparison() throws {
        let v10 = try #require(SemanticVersion(parsing: "1.0"))
        let v100 = try #require(SemanticVersion(parsing: "v1.0.0"))
        let v101 = try #require(SemanticVersion(parsing: "v1.0.1"))
        let v120Beta = try #require(SemanticVersion(parsing: "v1.2.0-beta.1"))
        let v200 = try #require(SemanticVersion(parsing: "2.0.0"))

        #expect(v10 == v100)
        #expect(v100 < v101)
        #expect(v101 < v120Beta)
        #expect(v120Beta < v200)
        #expect(SemanticVersion(parsing: "not-a-version") == nil)
    }

    @Test("Parses GitHub latest release JSON and extracts DMG asset")
    func parsesGitHubReleaseJSON() throws {
        let json = """
        {
          "tag_name": "v1.2.0",
          "name": "MacPulse v1.2.0",
          "body": "Added Timeline and in-app GitHub updates.",
          "html_url": "https://github.com/KacperBartlomiejczak/Mac-pulse/releases/tag/v1.2.0",
          "published_at": "2026-12-13T20:00:00Z",
          "assets": [
            {
              "name": "checksums.txt",
              "size": 128,
              "browser_download_url": "https://github.com/KacperBartlomiejczak/Mac-pulse/releases/download/v1.2.0/checksums.txt"
            },
            {
              "name": "MacPulse-1.2.0.dmg",
              "size": 12456789,
              "browser_download_url": "https://github.com/KacperBartlomiejczak/Mac-pulse/releases/download/v1.2.0/MacPulse-1.2.0.dmg"
            }
          ]
        }
        """

        let release = try GitHubReleaseUpdateService.parseReleaseJSON(Data(json.utf8))
        #expect(release.version == SemanticVersion(major: 1, minor: 2, patch: 0))
        #expect(release.tagName == "v1.2.0")
        #expect(release.dmgAssetName == "MacPulse-1.2.0.dmg")
        #expect(release.dmgSizeBytes == 12_456_789)
        #expect(release.hasDirectDownload)
    }

    @Test("Detects newer version, downloads DMG, and opens installer automatically")
    @MainActor
    func detectsAndDownloadsNewerRelease() async {
        let release = AppReleaseInfo(
            version: SemanticVersion(major: 1, minor: 2, patch: 0),
            tagName: "v1.2.0",
            title: "MacPulse v1.2.0",
            releaseNotes: "New features",
            htmlURL: URL(string: "https://github.com/KacperBartlomiejczak/Mac-pulse/releases/tag/v1.2.0")!,
            dmgAssetName: "MacPulse-1.2.0.dmg",
            dmgDownloadURL: URL(string: "https://github.com/KacperBartlomiejczak/Mac-pulse/releases/download/v1.2.0/MacPulse-1.2.0.dmg")!,
            dmgSizeBytes: 10_000_000
        )
        let downloadedFile = URL(fileURLWithPath: "/tmp/MacPulse-1.2.0.dmg")
        var openedFiles: [URL] = []

        let vm = AppUpdateViewModel(
            currentVersion: SemanticVersion(major: 1, minor: 0, patch: 1),
            provider: MockUpdateProvider(fetchBehavior: .release(release), downloadResultURL: downloadedFile),
            onOpenFile: { openedFiles.append($0) }
        )

        await vm.checkForUpdates()
        #expect(vm.state == .updateAvailable(release))

        vm.downloadUpdate(autoOpen: true)
        try? await Task.sleep(for: .milliseconds(30))

        #expect(vm.state == .readyToInstall(release: release, localFileURL: downloadedFile))
        #expect(openedFiles == [downloadedFile])
    }

    @Test("Reports up-to-date when latest equals current and suppresses errors on silent launch check")
    @MainActor
    func reportsUpToDateAndHandlesSilentFailure() async {
        let current = SemanticVersion(major: 1, minor: 0, patch: 1)
        let sameRelease = AppReleaseInfo(
            version: current,
            tagName: "v1.0.1",
            title: "MacPulse v1.0.1",
            releaseNotes: "",
            htmlURL: URL(string: "https://github.com/KacperBartlomiejczak/Mac-pulse/releases/tag/v1.0.1")!
        )

        let upToDateVM = AppUpdateViewModel(
            currentVersion: current,
            provider: MockUpdateProvider(fetchBehavior: .release(sameRelease), downloadResultURL: nil)
        )
        await upToDateVM.checkForUpdates()
        if case .upToDate(let version, _) = upToDateVM.state {
            #expect(version == current)
        } else {
            Issue.record("Expected .upToDate state, got \(upToDateVM.state)")
        }

        let failingVM = AppUpdateViewModel(
            currentVersion: current,
            provider: MockUpdateProvider(fetchBehavior: .failure(GitHubUpdateError.httpError(503)), downloadResultURL: nil)
        )
        await failingVM.checkOnLaunchIfNeeded()
        #expect(failingVM.state == .idle)

        await failingVM.checkForUpdates(silent: false)
        if case .failed = failingVM.state {
            // Expected
        } else {
            Issue.record("Expected .failed state on explicit check")
        }
    }
}
