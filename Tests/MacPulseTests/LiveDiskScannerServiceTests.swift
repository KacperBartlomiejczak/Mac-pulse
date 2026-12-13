import Foundation
import MacPulseCore
import Testing

@Suite("LiveDiskScannerService")
struct LiveDiskScannerServiceTests {
    @Test("Scans files and aggregates folder sizes above threshold in descending order")
    func scansDirectoryAndAggregatesFolders() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("MacPulseDiskScannerTest-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let mediaDir = root.appendingPathComponent("Media", isDirectory: true)
        let nestedDir = mediaDir.appendingPathComponent("Clips", isDirectory: true)
        let docsDir = root.appendingPathComponent("Docs", isDirectory: true)
        try FileManager.default.createDirectory(at: nestedDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: docsDir, withIntermediateDirectories: true)

        let largeVideo = nestedDir.appendingPathComponent("capture.mp4")
        let mediumArchive = mediaDir.appendingPathComponent("assets.zip")
        let smallNote = docsDir.appendingPathComponent("note.txt")

        try Data(repeating: 0xAB, count: 64 * 1024).write(to: largeVideo)
        try Data(repeating: 0xCD, count: 24 * 1024).write(to: mediumArchive)
        try Data(repeating: 0xEF, count: 2 * 1024).write(to: smallNote)

        let service = LiveDiskScannerService()
        let result = await service.scan(
            directory: root,
            minimumFileSizeBytes: 16 * 1024,
            maxResults: 50,
            onProgress: { _ in }
        )

        #expect(result.wasCancelled == false)
        #expect(result.progress.scannedFilesCount == 3)
        #expect(result.files.count == 2)

        let largestFile = try #require(result.files.first)
        #expect(largestFile.name == "capture.mp4")
        #expect(largestFile.category == .video)
        #expect(largestFile.sizeBytes >= 64 * 1024)

        let secondFile = try #require(result.files.dropFirst().first)
        #expect(secondFile.name == "assets.zip")
        #expect(secondFile.category == .archive)

        // Media aggregates both capture.mp4 and assets.zip, so it should be the largest folder
        let largestFolder = try #require(result.folders.first)
        #expect(largestFolder.name == "Media")
        #expect(largestFolder.kind == .folder)
        #expect(largestFolder.itemCount == 2)
        #expect(largestFolder.sizeBytes >= (64 + 24) * 1024)

        // Hierarchical treemap root node mirrors scanned directory structure
        let rootNode = try #require(result.rootNode)
        #expect(rootNode.itemCount == 3)
        #expect(rootNode.children.map(\.name) == ["Media", "Docs"])

        let mediaNode = try #require(rootNode.children.first { $0.name == "Media" })
        #expect(mediaNode.children.map(\.name) == ["Clips", "assets.zip"])

        let clipsNode = try #require(mediaNode.children.first { $0.name == "Clips" })
        #expect(clipsNode.children.map(\.name) == ["capture.mp4"])
    }

    @Test("Respects maxResults limit and skips symlinks")
    func respectsMaxResultsAndSkipsSymlinks() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("MacPulseDiskScannerLimit-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let fileA = root.appendingPathComponent("a.bin")
        let fileB = root.appendingPathComponent("b.bin")
        let fileC = root.appendingPathComponent("c.bin")
        try Data(repeating: 1, count: 16 * 1024).write(to: fileA)
        try Data(repeating: 2, count: 32 * 1024).write(to: fileB)
        try Data(repeating: 3, count: 48 * 1024).write(to: fileC)

        let symlink = root.appendingPathComponent("link_to_c.bin")
        try FileManager.default.createSymbolicLink(at: symlink, withDestinationURL: fileC)

        let service = LiveDiskScannerService()
        let result = await service.scan(
            directory: root,
            minimumFileSizeBytes: 1024,
            maxResults: 2,
            onProgress: { _ in }
        )

        #expect(result.progress.scannedFilesCount == 3)
        #expect(result.files.count == 2)
        #expect(result.files.map(\.name) == ["c.bin", "b.bin"])
    }
}
