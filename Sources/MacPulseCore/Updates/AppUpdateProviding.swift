import Foundation

public protocol AppUpdateProviding: Sendable {
    func fetchLatestRelease() async throws -> AppReleaseInfo
    func downloadRelease(
        _ release: AppReleaseInfo,
        onProgress: @escaping @Sendable (Double, Int64, Int64) -> Void
    ) async throws -> URL
}
