import Foundation

public struct DuplicateScanResult: Sendable, Equatable {
    public let rootURL: URL
    public let scannedFileCount: Int
    public let duplicateGroups: [DuplicateGroup]
    /// Duże pliki (kandydaci na „stare i nieużywane”); filtr wieku nakłada ViewModel.
    public let largeFiles: [ScannedFile]

    public init(rootURL: URL, scannedFileCount: Int, duplicateGroups: [DuplicateGroup], largeFiles: [ScannedFile]) {
        self.rootURL = rootURL
        self.scannedFileCount = scannedFileCount
        self.duplicateGroups = duplicateGroups
        self.largeFiles = largeFiles
    }

    /// Wynik po usunięciu wskazanych plików: grupy z jednym plikiem znikają.
    func removing(fileIDs: Set<String>) -> DuplicateScanResult {
        let groups = duplicateGroups.compactMap { group -> DuplicateGroup? in
            let remaining = group.files.filter { !fileIDs.contains($0.id) }
            guard remaining.count > 1 else { return nil }
            return DuplicateGroup(id: group.id, sizeBytes: group.sizeBytes, files: remaining)
        }
        return DuplicateScanResult(
            rootURL: rootURL,
            scannedFileCount: scannedFileCount,
            duplicateGroups: groups,
            largeFiles: largeFiles.filter { !fileIDs.contains($0.id) }
        )
    }
}
