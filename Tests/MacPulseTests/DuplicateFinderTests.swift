import Foundation
import Testing
@testable import MacPulseCore

@Suite("DuplicateFinder")
struct DuplicateFinderTests {
    private func file(_ path: String, size: UInt64, created: TimeInterval = 0) -> ScannedFile {
        ScannedFile(
            url: URL(fileURLWithPath: path),
            sizeBytes: size,
            creationDate: Date(timeIntervalSince1970: created)
        )
    }

    /// Udawany hasher: zawartość pliku to jego nazwa bez numeru kopii (np. "a-1" i "a-2" → "a").
    private func contentHasher(_ url: URL, _ limit: Int?) throws -> String {
        String(url.deletingPathExtension().lastPathComponent.split(separator: "-").first ?? "")
    }

    @Test("Files with equal size and content form one group, oldest first")
    func groupsDuplicates() throws {
        let newer = file("/x/a-1.bin", size: 5_000_000, created: 200)
        let older = file("/y/a-2.bin", size: 5_000_000, created: 100)
        let unique = file("/x/b-1.bin", size: 7_000_000)

        let groups = try DuplicateFinder.findDuplicates(in: [newer, older, unique], hasher: contentHasher)

        #expect(groups.count == 1)
        #expect(groups[0].files.map(\.id) == [older.id, newer.id])
        #expect(groups[0].original == older)
        #expect(groups[0].wastedBytes == 5_000_000)
    }

    @Test("Same size but different content is not a duplicate")
    func sameSizeDifferentContent() throws {
        let groups = try DuplicateFinder.findDuplicates(
            in: [file("/a-1", size: 10), file("/b-1", size: 10)],
            hasher: contentHasher
        )
        #expect(groups.isEmpty)
    }

    @Test("Files with a unique size are never hashed")
    func uniqueSizesSkipHashing() throws {
        var hashed: [URL] = []
        _ = try DuplicateFinder.findDuplicates(
            in: [file("/a-1", size: 1), file("/a-2", size: 2)],
            hasher: { url, _ in hashed.append(url); return "x" }
        )
        #expect(hashed.isEmpty)
    }

    @Test("Unreadable files are skipped instead of failing the scan")
    func unreadableFilesSkipped() throws {
        struct Unreadable: Error {}
        let groups = try DuplicateFinder.findDuplicates(
            in: [file("/a-1", size: 3), file("/a-2", size: 3), file("/locked-1", size: 3)],
            hasher: { url, limit in
                if url.path.contains("locked") { throw Unreadable() }
                return try contentHasher(url, limit)
            }
        )
        #expect(groups.count == 1)
        #expect(groups[0].files.count == 2)
    }

    @Test("Groups are sorted by reclaimable space")
    func sortedByWaste() throws {
        let groups = try DuplicateFinder.findDuplicates(
            in: [
                file("/s-1", size: 10), file("/s-2", size: 10),
                file("/b-1", size: 1_000), file("/b-2", size: 1_000), file("/b-3", size: 1_000)
            ],
            hasher: contentHasher
        )
        #expect(groups.map(\.wastedBytes) == [2_000, 10])
    }

    @Test("Cancellation stops the search")
    func cancellation() {
        #expect(throws: CancellationError.self) {
            try DuplicateFinder.findDuplicates(
                in: [file("/a-1", size: 3), file("/a-2", size: 3)],
                hasher: contentHasher,
                isCancelled: { true }
            )
        }
    }

    @Test("Real files: hashing tells identical and different contents apart")
    func realFiles() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        // Większe niż 64 KB i różne dopiero na końcu — wymusza pełne porównanie.
        let base = Data(repeating: 7, count: 100_000)
        var different = base
        different[different.count - 1] = 8

        let urls = ["one", "two", "three"].map { dir.appendingPathComponent($0) }
        try base.write(to: urls[0])
        try base.write(to: urls[1])
        try different.write(to: urls[2])

        let files = urls.map { ScannedFile(url: $0, sizeBytes: 100_000) }
        let groups = try DuplicateFinder.findDuplicates(in: files)

        #expect(groups.count == 1)
        #expect(Set(groups[0].files.map(\.name)) == ["one", "two"])
    }

    @Test(
        "Stale files respect the chosen age and minimum size",
        arguments: [(StaleFileAge.threeMonths, 2), (.sixMonths, 1), (.twelveMonths, 0)]
    )
    func staleFiles(age: StaleFileAge, expectedCount: Int) {
        let calendar = Calendar(identifier: .gregorian)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        func monthsAgo(_ months: Int) -> Date { calendar.date(byAdding: .month, value: -months, to: now)! }

        let files = [
            ScannedFile(url: URL(fileURLWithPath: "/four"), sizeBytes: 100, modificationDate: monthsAgo(4)),
            ScannedFile(url: URL(fileURLWithPath: "/eight"), sizeBytes: 100, modificationDate: monthsAgo(8)),
            ScannedFile(url: URL(fileURLWithPath: "/recent"), sizeBytes: 100, modificationDate: monthsAgo(1)),
            ScannedFile(url: URL(fileURLWithPath: "/small"), sizeBytes: 10, modificationDate: monthsAgo(20)),
            // Stary plik, ale niedawno otwarty — nie jest „nieużywany”.
            ScannedFile(url: URL(fileURLWithPath: "/opened"), sizeBytes: 100, modificationDate: monthsAgo(20), lastUsedDate: monthsAgo(1))
        ]

        let stale = DuplicateFinder.staleFiles(in: files, olderThan: age, minimumSize: 50, now: now, calendar: calendar)
        #expect(stale.count == expectedCount)
    }
}
