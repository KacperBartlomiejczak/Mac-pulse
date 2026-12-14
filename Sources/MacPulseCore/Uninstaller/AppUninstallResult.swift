import Foundation

public struct AppUninstallResult: Sendable, Equatable {
    public let appTrashed: Bool
    public let trashedLeftoverIDs: Set<String>
    public let reclaimedBytes: UInt64
    public let failedCount: Int

    public init(
        appTrashed: Bool,
        trashedLeftoverIDs: Set<String>,
        reclaimedBytes: UInt64,
        failedCount: Int
    ) {
        self.appTrashed = appTrashed
        self.trashedLeftoverIDs = trashedLeftoverIDs
        self.reclaimedBytes = reclaimedBytes
        self.failedCount = failedCount
    }
}
