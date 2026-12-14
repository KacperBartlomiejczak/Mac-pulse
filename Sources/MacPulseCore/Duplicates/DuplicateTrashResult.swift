import Foundation

public struct DuplicateTrashResult: Sendable, Equatable {
    public let trashedFileIDs: Set<String>
    public let reclaimedBytes: UInt64
    public let failedCount: Int

    public init(trashedFileIDs: Set<String>, reclaimedBytes: UInt64, failedCount: Int) {
        self.trashedFileIDs = trashedFileIDs
        self.reclaimedBytes = reclaimedBytes
        self.failedCount = failedCount
    }
}
