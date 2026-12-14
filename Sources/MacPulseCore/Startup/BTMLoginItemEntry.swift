import Foundation

public struct BTMLoginItemEntry: Equatable, Sendable {
    public let name: String
    public let identifier: String
    public let url: URL?
    public let isEnabled: Bool
    public let isAppLoginItem: Bool

    public init(
        name: String,
        identifier: String,
        url: URL?,
        isEnabled: Bool,
        isAppLoginItem: Bool
    ) {
        self.name = name
        self.identifier = identifier
        self.url = url
        self.isEnabled = isEnabled
        self.isAppLoginItem = isAppLoginItem
    }
}
