import Foundation
import Testing
@testable import MacPulseCore

@Suite("LeftoverMatcher")
struct LeftoverMatcherTests {
    @Test(
        "Matches by bundle identifier",
        arguments: [
            ("com.acme.Editor", LeftoverLocation.applicationSupport),
            ("com.acme.Editor.plist", .preferences),
            ("com.acme.editor.helper.plist", .preferences),
            ("com.acme.Editor.savedState", .savedState),
            ("ABCDE12345.com.acme.Editor", .groupContainers),
            ("com.acme.Editor", .containers)
        ]
    )
    func matchesBundleID(entry: String, location: LeftoverLocation) {
        #expect(LeftoverMatcher.matches(entryName: entry, location: location, bundleID: "com.acme.Editor", appName: "Editor"))
    }

    @Test(
        "Rejects unrelated or prefix-colliding entries",
        arguments: [
            ("com.acme.EditorPro.plist", LeftoverLocation.preferences),
            ("com.acme.plist", .preferences),
            ("XYZ.com.acme.Editor", .containers),
            ("Editor", .preferences),
            ("Editors", .applicationSupport)
        ]
    )
    func rejectsUnrelated(entry: String, location: LeftoverLocation) {
        #expect(!LeftoverMatcher.matches(entryName: entry, location: location, bundleID: "com.acme.Editor", appName: "Editor"))
    }

    @Test("Exact app name allowed only in name-friendly locations")
    func exactNameMatch() {
        #expect(LeftoverMatcher.matches(entryName: "Editor", location: .applicationSupport, bundleID: nil, appName: "Editor"))
        #expect(LeftoverMatcher.matches(entryName: "editor", location: .caches, bundleID: nil, appName: "Editor"))
        #expect(!LeftoverMatcher.matches(entryName: "Editor", location: .containers, bundleID: nil, appName: "Editor"))
    }

    @Test("Short app names never match by name")
    func shortNameIgnored() {
        #expect(!LeftoverMatcher.matches(entryName: "Go", location: .applicationSupport, bundleID: nil, appName: "Go"))
    }
}

@Suite("LiveAppUninstallerService file scanning")
struct LiveAppUninstallerServiceTests {
    private func makeTempHome() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("uninstaller-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func write(_ relative: String, in root: URL, bytes: Int = 10) throws {
        let url = root.appendingPathComponent(relative)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(repeating: 1, count: bytes).write(to: url)
    }

    @Test("Finds leftovers across Library locations and skips unrelated files")
    func scanLeftovers() throws {
        let home = try makeTempHome()
        defer { try? FileManager.default.removeItem(at: home) }

        try write("Library/Application Support/com.acme.Editor/data.db", in: home, bytes: 5000)
        try write("Library/Preferences/com.acme.Editor.plist", in: home)
        try write("Library/Caches/Editor/cache.bin", in: home)
        try write("Library/Preferences/com.other.App.plist", in: home)

        let leftovers = LiveAppUninstallerService.scanLeftovers(homeURL: home, bundleID: "com.acme.Editor", appName: "Editor")
        let names = Set(leftovers.map(\.name))

        #expect(names == ["com.acme.Editor", "com.acme.Editor.plist", "Editor"])
        #expect(leftovers.first?.name == "com.acme.Editor")
    }

    @Test("Lists .app bundles one level deep and flags Apple apps as protected")
    func listsApps() throws {
        let root = try makeTempHome()
        defer { try? FileManager.default.removeItem(at: root) }

        try FileManager.default.createDirectory(at: root.appendingPathComponent("Zeta.app"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: root.appendingPathComponent("Utilities/Alpha.app"), withIntermediateDirectories: true)
        try write("notes.txt", in: root)

        let apps = LiveAppUninstallerService.scanApplications(in: [root], runningBundleIDs: [])
        #expect(apps.map(\.name) == ["Alpha", "Zeta"])
        #expect(LiveAppUninstallerService.isProtected(bundleID: "com.apple.Safari", url: root))
        #expect(!LiveAppUninstallerService.isProtected(bundleID: "com.acme.Editor", url: root))
    }
}
