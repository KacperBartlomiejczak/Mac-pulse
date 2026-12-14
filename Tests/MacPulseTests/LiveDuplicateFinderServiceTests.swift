import Foundation
import Testing
@testable import MacPulseCore

@Suite("LiveDuplicateFinderService")
struct LiveDuplicateFinderServiceTests {
    @Test("Scanning skips Library, hidden files, packages and files below the minimum size")
    func scanRespectsExclusions() async throws {
        let fm = FileManager.default
        let home = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString).standardizedFileURL
        defer { try? fm.removeItem(at: home) }

        let payload = Data(repeating: 1, count: 2_000)
        func write(_ relative: String, _ data: Data = payload) throws {
            let url = home.appendingPathComponent(relative)
            try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url)
        }

        try write("Documents/report.pdf")
        try write("Downloads/report copy.pdf")
        try write("Library/Caches/report.pdf")
        try write(".hidden/report.pdf")
        try write("Applications/Tool.app/Contents/report.pdf")
        try write("Documents/tiny.txt", Data(repeating: 1, count: 10))

        let service = LiveDuplicateFinderService(homeURL: home)
        let result = try await service.scan(root: home, minimumSize: 100, largeFileMinimumSize: 1_000) { _ in }

        #expect(result.scannedFileCount == 2)
        #expect(result.duplicateGroups.count == 1)
        #expect(Set(result.duplicateGroups[0].files.map(\.name)) == ["report.pdf", "report copy.pdf"])
        #expect(result.largeFiles.count == 2)
    }

    @Test("Moving to Trash reports trashed files and reclaimed bytes")
    func moveToTrash() async throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: dir) }

        let url = dir.appendingPathComponent("copy.bin")
        try Data(repeating: 1, count: 10).write(to: url)
        let existing = ScannedFile(url: url, sizeBytes: 10)
        let missing = ScannedFile(url: dir.appendingPathComponent("gone.bin"), sizeBytes: 5)

        let result = await LiveDuplicateFinderService().moveToTrash([existing, missing])

        #expect(result.trashedFileIDs == [existing.id])
        #expect(result.reclaimedBytes == 10)
        #expect(result.failedCount == 1)
        #expect(!fm.fileExists(atPath: url.path))
    }
}
