import Foundation
import Testing
@testable import MacPulseCore

@Suite("Uninstaller administrator fallback")
struct AppUninstallerAdminTrashTests {
    @Test("The command quotes paths, moves to Trash and hands ownership back to the user")
    func command() {
        let command = LiveAppUninstallerService.administratorTrashCommand(
            source: URL(fileURLWithPath: "/Applications/Bob's App.app"),
            destination: URL(fileURLWithPath: "/Users/me/.Trash/Bob's App.app"),
            uid: 501,
            gid: 20
        )
        #expect(command == #"export LC_ALL=C; /bin/mv '/Applications/Bob'\''s App.app' '/Users/me/.Trash/Bob'\''s App.app' && /usr/sbin/chown -R 501:20 '/Users/me/.Trash/Bob'\''s App.app'"#)
    }

    @Test("Trash destination does not overwrite an item already in the Trash")
    func uniqueDestination() throws {
        let trash = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: trash, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: trash) }
        let app = URL(fileURLWithPath: "/Applications/Editor.app")

        #expect(LiveAppUninstallerService.trashDestination(for: app, trashURL: trash).lastPathComponent == "Editor.app")
        try FileManager.default.createDirectory(at: trash.appendingPathComponent("Editor.app"), withIntermediateDirectories: false)
        #expect(LiveAppUninstallerService.trashDestination(for: app, trashURL: trash).lastPathComponent == "Editor 2.app")
    }
}
