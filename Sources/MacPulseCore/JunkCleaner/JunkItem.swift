import Foundation

public struct JunkItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let url: URL
    public let name: String
    public let category: JunkCategory
    public let sizeBytes: UInt64
    public let itemCount: Int
    public let modifiedDate: Date?

    public init(
        url: URL,
        name: String? = nil,
        category: JunkCategory,
        sizeBytes: UInt64,
        itemCount: Int = 1,
        modifiedDate: Date? = nil
    ) {
        let standardized = url.standardizedFileURL
        self.id = standardized.path
        self.url = standardized
        self.name = name ?? (standardized.lastPathComponent.isEmpty ? standardized.path : standardized.lastPathComponent)
        self.category = category
        self.sizeBytes = sizeBytes
        self.itemCount = max(1, itemCount)
        self.modifiedDate = modifiedDate
    }

    public var path: String {
        url.path
    }
}
