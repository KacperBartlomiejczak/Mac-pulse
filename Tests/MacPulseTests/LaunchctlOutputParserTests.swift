import Foundation
import Testing
@testable import MacPulseCore

struct LaunchctlOutputParserTests {
    @Test("Parsuje oba formaty launchctl print-disabled (disabled/enabled oraz true/false)")
    func parsesPrintDisabledFormats() {
        let sample = """
        disabled services = {
            "com.example.off" => disabled
            "com.example.on" => enabled
            "com.legacy.off" => true
            "com.legacy.on" => false
        }
        """

        let parsed = LaunchctlOutputParser.parsePrintDisabled(sample)

        #expect(parsed["com.example.off"] == true)
        #expect(parsed["com.example.on"] == false)
        #expect(parsed["com.legacy.off"] == true)
        #expect(parsed["com.legacy.on"] == false)
        #expect(parsed.count == 4)
    }

    @Test("Parsuje wynik launchctl list z aktywnym PID oraz nieaktywnym myślnikiem")
    func parsesLaunchctlList() {
        let sample = """
        PID\tStatus\tLabel
        4215\t0\tcom.docker.helper
        -\t0\tcom.google.keystone.agent
        -\t78\tcom.broken.service
        """

        let parsed = LaunchctlOutputParser.parseLaunchctlList(sample)

        #expect(parsed["com.docker.helper"] == LaunchctlJobState(pid: 4215, lastExitStatus: 0, label: "com.docker.helper"))
        #expect(parsed["com.google.keystone.agent"] == LaunchctlJobState(pid: nil, lastExitStatus: 0, label: "com.google.keystone.agent"))
        #expect(parsed["com.broken.service"] == LaunchctlJobState(pid: nil, lastExitStatus: 78, label: "com.broken.service"))
    }

    @Test("Parsuje wpisy Login Items z sfltool dumpbtm i pomija elementy Apple")
    func parsesSfltoolDumpBTM() {
        let sample = """
        ========================
        Records for UID 501
        ========================
         #1:
                UUID: 1111-2222
                Name: Raycast
                Type: login item (0x4)
         Disposition: [enabled, allowed, visible, notified] (0x0b)
          Identifier: com.raycast.macos
                 URL: file:///Applications/Raycast.app/

         #2:
                UUID: 3333-4444
                Name: AppleHelper
                Type: login item (0x4)
         Disposition: [enabled] (0x01)
          Identifier: com.apple.helper
                 URL: file:///System/Library/CoreServices/AppleHelper.app/

         #3:
                UUID: 5555-6666
                Name: Slack
                Type: app (0x2)
         Disposition: [disabled, disallowed] (0x00)
          Identifier: com.tinyspeck.slackmacgap
                 URL: file:///Applications/Slack.app/
        """

        let entries = LaunchctlOutputParser.parseSfltoolDumpBTM(sample)

        #expect(entries.count == 2)
        #expect(entries[0].name == "Raycast")
        #expect(entries[0].identifier == "com.raycast.macos")
        #expect(entries[0].isEnabled == true)
        #expect(entries[0].url?.path == "/Applications/Raycast.app")

        #expect(entries[1].name == "Slack")
        #expect(entries[1].isEnabled == false)
    }

    @Test("LiveStartupManagerService skanuje tymczasowy katalog LaunchAgents bez live launchctl")
    func liveServiceScansTemporaryLaunchAgentsDirectory() async throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("macpulse-startup-test-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let plistURL = tempDir.appendingPathComponent("com.macpulse.testagent.plist")
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0">
        <dict>
            <key>Label</key>
            <string>com.macpulse.testagent</string>
            <key>Program</key>
            <string>/usr/bin/true</string>
            <key>RunAtLoad</key>
            <true/>
        </dict>
        </plist>
        """
        try Data(xml.utf8).write(to: plistURL)

        let emptyDir = tempDir.appendingPathComponent("empty", isDirectory: true)
        try FileManager.default.createDirectory(at: emptyDir, withIntermediateDirectories: true)

        let service = LiveStartupManagerService(
            userLaunchAgentsURL: tempDir,
            systemLaunchAgentsURL: emptyDir,
            systemLaunchDaemonsURL: emptyDir,
            applicationsURLs: [],
            includeLiveSystemQueries: false
        )

        let summary = await service.scanItems()
        #expect(summary.items.count == 1)

        let item = try #require(summary.items.first)
        #expect(item.label == "com.macpulse.testagent")
        #expect(item.category == .userLaunchAgent)
        #expect(item.isEnabled == true)
        #expect(item.isManageable == true)
        #expect(item.runAtLoad == true)
    }
}
