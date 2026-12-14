import Foundation

public struct AppLeftover: Identifiable, Hashable, Sendable {
    public let id: String
    public let url: URL
    public let location: LeftoverLocation
    public let sizeBytes: UInt64

    public var name: String { url.lastPathComponent }

    public init(url: URL, location: LeftoverLocation, sizeBytes: UInt64) {
        self.id = url.path
        self.url = url
        self.location = location
        self.sizeBytes = sizeBytes
    }
}
