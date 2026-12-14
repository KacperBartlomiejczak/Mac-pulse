import Foundation

public struct StartupScanSummary: Sendable {
    public let items: [StartupItem]
    public let scannedAt: Date

    public init(items: [StartupItem], scannedAt: Date = Date()) {
        self.items = items
        self.scannedAt = scannedAt
    }
}
