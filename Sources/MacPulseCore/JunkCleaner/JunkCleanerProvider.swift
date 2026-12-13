import Foundation

public protocol JunkCleanerProvider: Sendable {
    func scan(onProgress: @escaping @Sendable (String) -> Void) async -> JunkScanSummary
    func moveToTrash(items: [JunkItem]) async -> JunkCleanupResult
}
