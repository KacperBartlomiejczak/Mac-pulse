import Foundation

public struct InstalledApp: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let bundleID: String?
    public let version: String?
    public let url: URL
    public let isProtected: Bool
    public let isRunning: Bool

    public init(
        name: String,
        bundleID: String?,
        version: String? = nil,
        url: URL,
        isProtected: Bool = false,
        isRunning: Bool = false
    ) {
        self.id = url.path
        self.name = name
        self.bundleID = bundleID
        self.version = version
        self.url = url
        self.isProtected = isProtected
        self.isRunning = isRunning
    }
}
