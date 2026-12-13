import Foundation

public struct JunkScanSummary: Equatable, Sendable {
    public let items: [JunkItem]
    public let scannedLocationsCount: Int
    public let permissionDeniedCount: Int
    public let completedAt: Date
    public let wasCancelled: Bool

    public init(
        items: [JunkItem],
        scannedLocationsCount: Int,
        permissionDeniedCount: Int = 0,
        completedAt: Date = Date(),
        wasCancelled: Bool = false
    ) {
        self.items = items
        self.scannedLocationsCount = scannedLocationsCount
        self.permissionDeniedCount = permissionDeniedCount
        self.completedAt = completedAt
        self.wasCancelled = wasCancelled
    }
}
