import Foundation

public enum AppUpdateState: Sendable, Equatable {
    case idle
    case checking
    case upToDate(currentVersion: SemanticVersion, checkedAt: Date)
    case updateAvailable(AppReleaseInfo)
    case downloading(release: AppReleaseInfo, progress: Double, downloadedBytes: Int64, totalBytes: Int64)
    case readyToInstall(release: AppReleaseInfo, localFileURL: URL)
    case failed(String)

    public var availableRelease: AppReleaseInfo? {
        switch self {
        case .updateAvailable(let release),
             .downloading(let release, _, _, _),
             .readyToInstall(let release, _):
            release
        case .idle, .checking, .upToDate, .failed:
            nil
        }
    }

    public var isUpdateAvailable: Bool {
        availableRelease != nil
    }

    public var isBusy: Bool {
        switch self {
        case .checking, .downloading:
            true
        case .idle, .upToDate, .updateAvailable, .readyToInstall, .failed:
            false
        }
    }
}
