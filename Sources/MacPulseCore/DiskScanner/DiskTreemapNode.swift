import Foundation

public struct DiskTreemapNode: Identifiable, Hashable, Sendable {
    public let id: String
    public let url: URL
    public let name: String
    public let sizeBytes: UInt64
    public let kind: DiskScanItemKind
    public let category: DiskFileCategory
    public let itemCount: Int
    public let modifiedDate: Date?
    public let children: [DiskTreemapNode]
    public let isAggregatedOther: Bool

    public init(
        id: String? = nil,
        url: URL,
        name: String? = nil,
        sizeBytes: UInt64,
        kind: DiskScanItemKind,
        category: DiskFileCategory = .other,
        itemCount: Int = 1,
        modifiedDate: Date? = nil,
        children: [DiskTreemapNode] = [],
        isAggregatedOther: Bool = false
    ) {
        let standardized = url.standardizedFileURL
        self.id = id ?? standardized.path
        self.url = standardized
        self.name = name ?? (standardized.lastPathComponent.isEmpty ? standardized.path : standardized.lastPathComponent)
        self.sizeBytes = sizeBytes
        self.kind = kind
        self.category = kind == .file ? category : .other
        self.itemCount = itemCount
        self.modifiedDate = modifiedDate
        self.children = children
        self.isAggregatedOther = isAggregatedOther
    }

    public var path: String {
        url.path
    }

    public var canDrillDown: Bool {
        kind == .folder && !isAggregatedOther && !children.isEmpty
    }

    public func toDiskScanEntry() -> DiskScanEntry {
        DiskScanEntry(
            url: url,
            sizeBytes: sizeBytes,
            kind: kind,
            category: category,
            modifiedDate: modifiedDate,
            itemCount: itemCount
        )
    }

    public func node(withID targetID: String) -> DiskTreemapNode? {
        if id == targetID {
            return self
        }
        for child in children {
            if let found = child.node(withID: targetID) {
                return found
            }
        }
        return nil
    }

    public func removing(path targetPath: String) -> DiskTreemapNode? {
        if !isAggregatedOther && (path == targetPath || path.hasPrefix(targetPath + "/")) {
            return nil
        }

        guard kind == .folder, !children.isEmpty else {
            return self
        }

        var didChange = false
        var updatedChildren: [DiskTreemapNode] = []
        updatedChildren.reserveCapacity(children.count)

        for child in children {
            if let remaining = child.removing(path: targetPath) {
                if remaining != child {
                    didChange = true
                }
                updatedChildren.append(remaining)
            } else {
                didChange = true
            }
        }

        guard didChange else { return self }

        let recalculatedSize = updatedChildren.reduce(UInt64(0)) { $0 &+ $1.sizeBytes }
        let recalculatedCount = updatedChildren.reduce(0) { $0 + $1.itemCount }
        let sortedChildren = updatedChildren.sorted { lhs, rhs in
            if lhs.sizeBytes != rhs.sizeBytes {
                return lhs.sizeBytes > rhs.sizeBytes
            }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }

        return DiskTreemapNode(
            id: id,
            url: url,
            name: name,
            sizeBytes: recalculatedSize,
            kind: kind,
            category: category,
            itemCount: recalculatedCount,
            modifiedDate: modifiedDate,
            children: sortedChildren,
            isAggregatedOther: isAggregatedOther
        )
    }
}
