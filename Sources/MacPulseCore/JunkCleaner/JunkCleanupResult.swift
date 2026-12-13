import Foundation

public struct JunkCleanupResult: Equatable, Sendable {
    public let cleanedItemIDs: Set<String>
    public let reclaimedBytes: UInt64
    public let failedCount: Int

    public init(
        cleanedItemIDs: Set<String>,
        reclaimedBytes: UInt64,
        failedCount: Int
    ) {
        self.cleanedItemIDs = cleanedItemIDs
        self.reclaimedBytes = reclaimedBytes
        self.failedCount = failedCount
    }
}
