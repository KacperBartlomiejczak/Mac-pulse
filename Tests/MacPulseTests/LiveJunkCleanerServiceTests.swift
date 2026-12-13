import Foundation
import MacPulseCore
import Testing

@Suite("LiveJunkCleanerService")
struct LiveJunkCleanerServiceTests {
    @Test("Scans all junk categories without double-counting nested caches or excluded system caches")
    func scansCategoriesWithoutOverlap() async throws {
        let fakeHome = FileManager.default.temporaryDirectory
            .appendingPathComponent("MacPulseJunkCleanerTest-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: fakeHome, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: fakeHome) }

        let fileManager = FileManager.default
        let appCacheDir = fakeHome.appendingPathComponent("Library/Caches/com.example.App", isDirectory: true)
        let brewCacheDir = fakeHome.appendingPathComponent("Library/Caches/Homebrew", isDirectory: true)
        let excludedCloudKit = fakeHome.appendingPathComponent("Library/Caches/CloudKit", isDirectory: true)
        let logsDir = fakeHome.appendingPathComponent("Library/Logs", isDirectory: true)
        let derivedAppDir = fakeHome.appendingPathComponent("Library/Developer/Xcode/DerivedData/Demo-123", isDirectory: true)
        let downloadsDir = fakeHome.appendingPathComponent("Downloads", isDirectory: true)

        for dir in [appCacheDir, brewCacheDir, excludedCloudKit, logsDir, derivedAppDir, downloadsDir] {
            try fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        try Data(repeating: 1, count: 64 * 1024).write(to: derivedAppDir.appendingPathComponent("build.o"))
        try Data(repeating: 2, count: 48 * 1024).write(to: brewCacheDir.appendingPathComponent("bottle.tar.gz"))
        try Data(repeating: 3, count: 32 * 1024).write(to: appCacheDir.appendingPathComponent("cache.bin"))
        try Data(repeating: 4, count: 24 * 1024).write(to: excludedCloudKit.appendingPathComponent("protected.db"))
        try Data(repeating: 5, count: 16 * 1024).write(to: logsDir.appendingPathComponent("crash.log"))
        try Data(repeating: 6, count: 20 * 1024).write(to: downloadsDir.appendingPathComponent("Setup.dmg"))
        try Data(repeating: 7, count: 20 * 1024).write(to: downloadsDir.appendingPathComponent("document.pdf"))

        let service = LiveJunkCleanerService(homeDirectory: fakeHome)
        let summary = await service.scan(onProgress: { _ in })

        #expect(summary.wasCancelled == false)
        #expect(summary.items.count == 5)

        // Verify categories and absence of excluded / non-installer files
        let categoriesByName = Dictionary(uniqueKeysWithValues: summary.items.map { ($0.name, $0.category) })
        #expect(categoriesByName["Demo-123"] == .developerCaches)
        #expect(categoriesByName["Homebrew Cache"] == .packageManagers)
        #expect(categoriesByName["com.example.App"] == .userCaches)
        #expect(categoriesByName["crash.log"] == .userLogs)
        #expect(categoriesByName["Setup.dmg"] == .installers)
        #expect(categoriesByName["CloudKit"] == nil)
        #expect(categoriesByName["document.pdf"] == nil)

        // Verify descending size order
        let sizes = summary.items.map(\.sizeBytes)
        #expect(sizes == sizes.sorted(by: >))
    }
}
