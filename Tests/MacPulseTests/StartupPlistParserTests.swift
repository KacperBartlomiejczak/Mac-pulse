import Foundation
import Testing
@testable import MacPulseCore

struct StartupPlistParserTests {
    @Test("Parsuje standardowy plik LaunchAgent XML plist")
    func parsesStandardXMLPlist() throws {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>Label</key>
            <string>com.docker.helper</string>
            <key>ProgramArguments</key>
            <array>
                <string>/Applications/Docker.app/Contents/MacOS/DockerHelper</string>
                <string>--daemon</string>
            </array>
            <key>RunAtLoad</key>
            <true/>
            <key>KeepAlive</key>
            <dict>
                <key>SuccessfulExit</key>
                <false/>
            </dict>
            <key>StartInterval</key>
            <integer>3600</integer>
            <key>Disabled</key>
            <false/>
        </dict>
        </plist>
        """
        let data = try #require(xml.data(using: .utf8))
        let parsed = try #require(StartupPlistParser.parse(data: data, fallbackLabel: "fallback"))

        #expect(parsed.label == "com.docker.helper")
        #expect(parsed.programPath == "/Applications/Docker.app/Contents/MacOS/DockerHelper")
        #expect(parsed.programArguments.count == 2)
        #expect(parsed.runAtLoad == true)
        #expect(parsed.keepAlive == true)
        #expect(parsed.disabledInPlist == false)
        #expect(parsed.startInterval == 3600)
    }

    @Test("Używa fallbackLabel gdy brak klucza Label w plist")
    func usesFallbackLabelWhenMissing() throws {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0">
        <dict>
            <key>Program</key>
            <string>/usr/local/bin/my-agent</string>
            <key>Disabled</key>
            <true/>
        </dict>
        </plist>
        """
        let data = try #require(xml.data(using: .utf8))
        let parsed = try #require(StartupPlistParser.parse(data: data, fallbackLabel: "local.custom.agent"))

        #expect(parsed.label == "local.custom.agent")
        #expect(parsed.programPath == "/usr/local/bin/my-agent")
        #expect(parsed.disabledInPlist == true)
        #expect(parsed.runAtLoad == false)
        #expect(parsed.keepAlive == false)
    }

    @Test("Zwraca nil dla uszkodzonych danych plist")
    func returnsNilForInvalidData() {
        let data = Data("not a valid plist".utf8)
        #expect(StartupPlistParser.parse(data: data, fallbackLabel: "test") == nil)
    }

    @Test("Wyciąga czytelną nazwę aplikacji z .app w ścieżce programu")
    func derivesAppNameFromProgramPath() {
        let result = StartupPlistParser.deriveNames(
            label: "com.docker.helper",
            programPath: "/Applications/Docker.app/Contents/MacOS/DockerHelper"
        )
        #expect(result.displayName == "Docker")
        #expect(result.vendorName == "Docker")

        let appURL = StartupPlistParser.extractAppBundleURL(
            from: "/Applications/Docker.app/Contents/MacOS/DockerHelper"
        )
        #expect(appURL?.path == "/Applications/Docker.app")
    }

    @Test("Wyciąga nazwę i dostawcę z etykiety reverse-DNS oraz Homebrew")
    func derivesReadableNamesFromLabels() {
        let google = StartupPlistParser.deriveNames(label: "com.google.keystone.agent", programPath: nil)
        #expect(google.displayName == "Google Keystone Agent")
        #expect(google.vendorName == "Google")

        let brew = StartupPlistParser.deriveNames(label: "homebrew.mxcl.postgresql@16", programPath: nil)
        #expect(brew.displayName == "Postgresql@16")
        #expect(brew.vendorName == "Homebrew")
    }
}
