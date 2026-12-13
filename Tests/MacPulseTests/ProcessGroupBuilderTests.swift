import Foundation
import Testing
@testable import MacPulseCore

@Suite("ProcessGroupBuilder")
struct ProcessGroupBuilderTests {
    @Test("Groups direct children, grandchildren, and XPC bundle helpers under running regular apps")
    func groupsSubprocessesByParentAndBundlePath() throws {
        let chrome = ProcessEntry(
            pid: 100,
            parentPID: 1,
            name: "Google Chrome",
            bundleIdentifier: "com.google.Chrome",
            executablePath: "/Applications/Google Chrome.app",
            isApplication: true,
            isRegularApplication: true,
            cpuPercent: 12.0,
            memoryBytes: 400 * 1_048_576,
            networkDownloadBytesPerSecond: 100_000
        )
        let chromeRenderer = ProcessEntry(
            pid: 101,
            parentPID: 100,
            name: "Google Chrome Helper (Renderer)",
            executablePath: "/Applications/Google Chrome.app/Contents/Frameworks/Google Chrome Helper.app/Contents/MacOS/Google Chrome Helper",
            isApplication: false,
            isRegularApplication: false,
            cpuPercent: 25.0,
            memoryBytes: 600 * 1_048_576,
            networkDownloadBytesPerSecond: 200_000
        )
        let chromeGrandchild = ProcessEntry(
            pid: 102,
            parentPID: 101,
            name: "chrome_crashpad_handler",
            executablePath: "/usr/local/bin/crashpad",
            isApplication: false,
            isRegularApplication: false,
            cpuPercent: 1.0,
            memoryBytes: 20 * 1_048_576
        )
        let chromeXPCHelper = ProcessEntry(
            pid: 103,
            parentPID: 1, // Launched by launchd, matched via .app bundle path
            name: "Google Chrome Helper (GPU)",
            executablePath: "/Applications/Google Chrome.app/Contents/Frameworks/Google Chrome Helper (GPU).app/Contents/MacOS/Google Chrome Helper (GPU)",
            isApplication: false,
            isRegularApplication: false,
            cpuPercent: 8.0,
            memoryBytes: 250 * 1_048_576
        )
        let backgroundAgent = ProcessEntry(
            pid: 200,
            parentPID: 1,
            name: "CoreServicesUIAgent",
            bundleIdentifier: "com.apple.coreservices.uiagent",
            executablePath: "/System/Library/CoreServices/CoreServicesUIAgent.app",
            isApplication: true,
            isRegularApplication: false,
            cpuPercent: 0.5,
            memoryBytes: 30 * 1_048_576
        )
        let safari = ProcessEntry(
            pid: 300,
            parentPID: 1,
            name: "Safari",
            bundleIdentifier: "com.apple.Safari",
            executablePath: "/Applications/Safari.app",
            isApplication: true,
            isRegularApplication: true,
            cpuPercent: 5.0,
            memoryBytes: 300 * 1_048_576
        )

        let groups = ProcessGroupBuilder.buildRunningApplicationGroups(
            from: [chrome, chromeRenderer, chromeGrandchild, chromeXPCHelper, backgroundAgent, safari],
            sortField: .cpu,
            sortDirection: .descending
        )

        // Only regular apps appear at top level (backgroundAgent is excluded)
        #expect(groups.map(\.id) == [100, 300])

        let chromeGroup = try #require(groups.first)
        #expect(chromeGroup.totalProcessCount == 4)
        #expect(chromeGroup.subprocesses.map(\.pid) == [101, 103, 102])
        #expect(abs(chromeGroup.totalCPUPercent - 46.0) < 0.001)
        #expect(chromeGroup.totalMemoryBytes == 1_270 * 1_048_576)
        #expect(abs(chromeGroup.totalNetworkDownloadBytesPerSecond - 300_000) < 0.001)

        let safariGroup = try #require(groups.last)
        #expect(safariGroup.subprocesses.isEmpty)
        #expect(safariGroup.totalProcessCount == 1)
    }

    @Test("Filters groups when search matches a nested subprocess")
    func filtersByNestedSubprocessQuery() throws {
        let xcode = ProcessEntry(
            pid: 10,
            parentPID: 1,
            name: "Xcode",
            executablePath: "/Applications/Xcode.app",
            isApplication: true,
            isRegularApplication: true,
            cpuPercent: 10
        )
        let sourcekit = ProcessEntry(
            pid: 11,
            parentPID: 10,
            name: "SourceKitService",
            executablePath: "/Applications/Xcode.app/Contents/Developer/Toolchains/SourceKitService",
            isApplication: false,
            isRegularApplication: false,
            cpuPercent: 45
        )
        let notes = ProcessEntry(
            pid: 20,
            parentPID: 1,
            name: "Notes",
            executablePath: "/System/Applications/Notes.app",
            isApplication: true,
            isRegularApplication: true,
            cpuPercent: 1
        )

        let groups = ProcessGroupBuilder.buildRunningApplicationGroups(
            from: [xcode, sourcekit, notes],
            searchQuery: "sourcekit"
        )

        #expect(groups.count == 1)
        let matched = try #require(groups.first)
        #expect(matched.mainProcess.pid == 10)
        #expect(matched.subprocesses.map(\.pid) == [11])
    }

    @Test("Extracts root .app bundle path from nested helper executable paths")
    func extractsAppBundlePath() {
        #expect(
            ProcessEntry.extractAppBundlePath(
                from: "/Applications/Google Chrome.app/Contents/Frameworks/Google Chrome Helper.app/Contents/MacOS/Helper"
            ) == "/Applications/Google Chrome.app"
        )
        #expect(
            ProcessEntry.extractAppBundlePath(from: "/Applications/Safari.app") == "/Applications/Safari.app"
        )
        #expect(
            ProcessEntry.extractAppBundlePath(from: "/usr/sbin/syslogd") == nil
        )
    }
}
