import Foundation

/// Pojedynczy plik znaleziony przez skaner duplikatów i starych plików.
public struct ScannedFile: Identifiable, Hashable, Sendable {
    public let url: URL
    public let sizeBytes: UInt64
    public let creationDate: Date?
    public let modificationDate: Date?
    /// Data ostatniego otwarcia według Spotlight (`kMDItemLastUsedDate`), jeśli znana.
    public let lastUsedDate: Date?

    public var id: String { url.path }
    public var name: String { url.lastPathComponent }

    public init(
        url: URL,
        sizeBytes: UInt64,
        creationDate: Date? = nil,
        modificationDate: Date? = nil,
        lastUsedDate: Date? = nil
    ) {
        self.url = url.standardizedFileURL
        self.sizeBytes = sizeBytes
        self.creationDate = creationDate
        self.modificationDate = modificationDate
        self.lastUsedDate = lastUsedDate
    }

    /// Ostatni znany moment, w którym ktoś „dotknął” pliku (otwarcie, zmiana lub dodanie).
    public var lastActivityDate: Date {
        [lastUsedDate, modificationDate, creationDate].compactMap { $0 }.max() ?? .distantPast
    }

    /// Data używana do wskazania oryginału w grupie duplikatów (najstarszy plik).
    var originalSortDate: Date {
        creationDate ?? modificationDate ?? .distantFuture
    }
}
