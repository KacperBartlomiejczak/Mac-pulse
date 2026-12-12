import Foundation

public struct DiskScanEntry: Identifiable, Hashable, Sendable {
    public let id: String
    public let url: URL
    public let name: String
    public let path: String
    public let sizeBytes: UInt64
    public let kind: DiskScanItemKind
    public let category: DiskFileCategory
    public let modifiedDate: Date?
    public let itemCount: Int?

    public init(
        url: URL,
        name: String? = nil,
        sizeBytes: UInt64,
        kind: DiskScanItemKind,
        category: DiskFileCategory? = nil,
        modifiedDate: Date? = nil,
        itemCount: Int? = nil
    ) {
        let standardizedPath = url.standardizedFileURL.path
        self.id = "\(kind.rawValue)::\(standardizedPath)"
        self.url = url.standardizedFileURL
        self.name = name ?? url.lastPathComponent
        self.path = standardizedPath
        self.sizeBytes = sizeBytes
        self.kind = kind
        self.category = category ?? (kind == .folder ? .other : DiskFileCategory.classify(url: url))
        self.modifiedDate = modifiedDate
        self.itemCount = itemCount
    }

    public var isVeryLarge: Bool {
        sizeBytes >= 1_073_741_824 // >= 1 GB
    }

    public var isLarge: Bool {
        sizeBytes >= 268_435_456 // >= 256 MB
    }
}
