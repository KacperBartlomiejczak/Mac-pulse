import Foundation

public protocol DuplicateFinderProvider: Sendable {
    /// Skanuje `root` w poszukiwaniu duplikatów (pliki ≥ `minimumSize`) i dużych plików (≥ `largeFileMinimumSize`).
    func scan(
        root: URL,
        minimumSize: UInt64,
        largeFileMinimumSize: UInt64,
        progress: @escaping @Sendable (DuplicateScanProgress) -> Void
    ) async throws -> DuplicateScanResult

    func moveToTrash(_ files: [ScannedFile]) async -> DuplicateTrashResult
}
