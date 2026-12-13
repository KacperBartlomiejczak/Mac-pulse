import Foundation

public struct DiskScanResult: Equatable, Sendable {
    public let rootURL: URL
    public let files: [DiskScanEntry]
    public let folders: [DiskScanEntry]
    public let rootNode: DiskTreemapNode?
    public let progress: DiskScanProgress
    public let completedAt: Date
    public let wasCancelled: Bool

    public init(
        rootURL: URL,
        files: [DiskScanEntry],
        folders: [DiskScanEntry],
        rootNode: DiskTreemapNode? = nil,
        progress: DiskScanProgress,
        completedAt: Date = Date(),
        wasCancelled: Bool = false
    ) {
        self.rootURL = rootURL
        self.files = files
        self.folders = folders
        self.rootNode = rootNode
        self.progress = progress
        self.completedAt = completedAt
        self.wasCancelled = wasCancelled
    }
}
