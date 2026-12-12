import Foundation

public protocol DiskScannerProvider: Sendable {
    func scan(
        directory: URL,
        minimumFileSizeBytes: UInt64,
        maxResults: Int,
        onProgress: @escaping @Sendable (DiskScanProgress) -> Void
    ) async -> DiskScanResult

    func moveToTrash(url: URL) async throws -> URL?
}
