import Foundation

public struct AppLeftoverScan: Sendable {
    public let appSizeBytes: UInt64
    public let leftovers: [AppLeftover]

    public init(appSizeBytes: UInt64, leftovers: [AppLeftover]) {
        self.appSizeBytes = appSizeBytes
        self.leftovers = leftovers
    }
}
