import Foundation

/// Grupa plików o identycznej zawartości. Pierwszy plik to najstarszy (oryginał).
public struct DuplicateGroup: Identifiable, Hashable, Sendable {
    public let id: String
    public let sizeBytes: UInt64
    public let files: [ScannedFile]

    public init(id: String, sizeBytes: UInt64, files: [ScannedFile]) {
        self.id = id
        self.sizeBytes = sizeBytes
        self.files = files.sorted { lhs, rhs in
            if lhs.originalSortDate != rhs.originalSortDate {
                return lhs.originalSortDate < rhs.originalSortDate
            }
            return lhs.url.path.localizedStandardCompare(rhs.url.path) == .orderedAscending
        }
    }

    public var original: ScannedFile? { files.first }

    /// Miejsce, które da się odzyskać, zostawiając tylko jedną kopię.
    public var wastedBytes: UInt64 {
        sizeBytes * UInt64(max(files.count - 1, 0))
    }
}
