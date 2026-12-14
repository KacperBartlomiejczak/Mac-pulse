import Foundation
import ServiceManagement

public final class LiveStartupManagerService: StartupManagerProvider, Sendable {
    private let userLaunchAgentsURL: URL
    private let systemLaunchAgentsURL: URL
    private let systemLaunchDaemonsURL: URL
    private let applicationsURLs: [URL]
    private let includeLiveSystemQueries: Bool

    public init(
        userLaunchAgentsURL: URL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents", isDirectory: true),
        systemLaunchAgentsURL: URL = URL(fileURLWithPath: "/Library/LaunchAgents", isDirectory: true),
        systemLaunchDaemonsURL: URL = URL(fileURLWithPath: "/Library/LaunchDaemons", isDirectory: true),
        applicationsURLs: [URL] = [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications", isDirectory: true)
        ],
        includeLiveSystemQueries: Bool = true
    ) {
        self.userLaunchAgentsURL = userLaunchAgentsURL
        self.systemLaunchAgentsURL = systemLaunchAgentsURL
        self.systemLaunchDaemonsURL = systemLaunchDaemonsURL
        self.applicationsURLs = applicationsURLs
        self.includeLiveSystemQueries = includeLiveSystemQueries
    }

    public func scanItems() async -> StartupScanSummary {
        await Task.detached(priority: .userInitiated) { [self] in
            let uid = getuid()
            let disabledMap: [String: Bool]
            let runningMap: [String: LaunchctlJobState]
            let btmEntries: [BTMLoginItemEntry]

            if includeLiveSystemQueries {
                let disabledOutput = Self.runCommand("/bin/launchctl", arguments: ["print-disabled", "gui/\(uid)"])
                disabledMap = disabledOutput.map { LaunchctlOutputParser.parsePrintDisabled($0) } ?? [:]

                let listOutput = Self.runCommand("/bin/launchctl", arguments: ["list"])
                runningMap = listOutput.map { LaunchctlOutputParser.parseLaunchctlList($0) } ?? [:]

                let btmOutput = Self.runCommand("/usr/bin/sfltool", arguments: ["dumpbtm"])
                btmEntries = btmOutput.map { LaunchctlOutputParser.parseSfltoolDumpBTM($0) } ?? []
            } else {
                disabledMap = [:]
                runningMap = [:]
                btmEntries = []
            }

            var collected: [StartupItem] = []

            collected.append(contentsOf: scanLaunchDirectory(
                userLaunchAgentsURL,
                category: .userLaunchAgent,
                disabledMap: disabledMap,
                runningMap: runningMap
            ))

            collected.append(contentsOf: scanLaunchDirectory(
                systemLaunchAgentsURL,
                category: .systemLaunchAgent,
                disabledMap: disabledMap,
                runningMap: runningMap
            ))

            collected.append(contentsOf: scanLaunchDirectory(
                systemLaunchDaemonsURL,
                category: .systemLaunchDaemon,
                disabledMap: disabledMap,
                runningMap: runningMap
            ))

            collected.append(contentsOf: scanLoginItems(
                btmEntries: btmEntries,
                disabledMap: disabledMap,
                runningMap: runningMap
            ))

            collected.sort { lhs, rhs in
                if lhs.status.isActive != rhs.status.isActive {
                    return lhs.status.isActive && !rhs.status.isActive
                }
                if lhs.category != rhs.category {
                    return Self.categorySortOrder(lhs.category) < Self.categorySortOrder(rhs.category)
                }
                return lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
            }

            return StartupScanSummary(items: collected, scannedAt: Date())
        }.value
    }

    public func setEnabled(_ enabled: Bool, item: StartupItem) async throws {
        guard item.isManageable, let plistURL = item.plistURL else {
            throw StartupManagerError.notManageable
        }

        try await Task.detached(priority: .userInitiated) {
            let uid = getuid()
            let domain = "gui/\(uid)"
            let serviceTarget = "\(domain)/\(item.label)"

            if enabled {
                let enableResult = Self.runCommandWithStatus("/bin/launchctl", arguments: ["enable", serviceTarget])
                if enableResult.exitCode != 0 {
                    throw StartupManagerError.commandFailed(
                        enableResult.stderr.isEmpty ? "launchctl enable exit \(enableResult.exitCode)" : enableResult.stderr
                    )
                }
                // Best-effort bootstrap (jeśli agent jest już załadowany, macOS może zwrócić kod błędu 37/5 — to nie błąd).
                _ = Self.runCommandWithStatus("/bin/launchctl", arguments: ["bootstrap", domain, plistURL.path])
            } else {
                let disableResult = Self.runCommandWithStatus("/bin/launchctl", arguments: ["disable", serviceTarget])
                if disableResult.exitCode != 0 {
                    throw StartupManagerError.commandFailed(
                        disableResult.stderr.isEmpty ? "launchctl disable exit \(disableResult.exitCode)" : disableResult.stderr
                    )
                }
                // Best-effort bootout (jeśli agent nie był załadowany, ignorujemy kod wyjścia).
                _ = Self.runCommandWithStatus("/bin/launchctl", arguments: ["bootout", domain, plistURL.path])
            }
        }.value
    }

    public func moveToTrash(item: StartupItem) async throws {
        guard item.isManageable, let plistURL = item.plistURL else {
            throw StartupManagerError.notManageable
        }

        try await Task.detached(priority: .userInitiated) {
            let uid = getuid()
            let domain = "gui/\(uid)"
            let serviceTarget = "\(domain)/\(item.label)"

            _ = Self.runCommandWithStatus("/bin/launchctl", arguments: ["disable", serviceTarget])
            _ = Self.runCommandWithStatus("/bin/launchctl", arguments: ["bootout", domain, plistURL.path])

            do {
                try FileManager.default.trashItem(at: plistURL, resultingItemURL: nil)
            } catch {
                throw StartupManagerError.trashFailed(SystemErrorText.describe(error))
            }
        }.value
    }

    // MARK: - Scanning Helpers

    private func scanLaunchDirectory(
        _ directoryURL: URL,
        category: StartupItemCategory,
        disabledMap: [String: Bool],
        runningMap: [String: LaunchctlJobState]
    ) -> [StartupItem] {
        let fm = FileManager.default
        guard let contents = try? fm.contentsOfDirectory(
            at: directoryURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        var items: [StartupItem] = []

        for fileURL in contents where fileURL.pathExtension.lowercased() == "plist" {
            guard let data = try? Data(contentsOf: fileURL) else { continue }
            let fallbackLabel = fileURL.deletingPathExtension().lastPathComponent
            guard let parsed = StartupPlistParser.parse(data: data, fallbackLabel: fallbackLabel) else {
                continue
            }

            let isDisabledOverride = disabledMap[parsed.label]
            let isDisabled = isDisabledOverride ?? parsed.disabledInPlist
            let isEnabled = !isDisabled

            let jobState = runningMap[parsed.label]
            let status: StartupItemStatus
            if let pid = jobState?.pid, pid > 0 {
                status = .running(pid: pid)
            } else if isEnabled {
                status = .enabled
            } else {
                status = .disabled
            }

            let names = StartupPlistParser.deriveNames(label: parsed.label, programPath: parsed.programPath)
            let appBundleURL = StartupPlistParser.extractAppBundleURL(from: parsed.programPath)

            items.append(
                StartupItem(
                    id: "\(category.rawValue):\(parsed.label):\(fileURL.path)",
                    label: parsed.label,
                    displayName: names.displayName,
                    vendorName: names.vendorName,
                    category: category,
                    status: status,
                    isEnabled: isEnabled,
                    programPath: parsed.programPath,
                    programArguments: parsed.programArguments,
                    plistURL: fileURL,
                    appBundleURL: appBundleURL,
                    runAtLoad: parsed.runAtLoad,
                    keepAlive: parsed.keepAlive,
                    startInterval: parsed.startInterval
                )
            )
        }

        return items
    }

    private func scanLoginItems(
        btmEntries: [BTMLoginItemEntry],
        disabledMap: [String: Bool],
        runningMap: [String: LaunchctlJobState]
    ) -> [StartupItem] {
        var items: [StartupItem] = []
        var seenIdentifiers: Set<String> = []

        // 1. Wpisy z Background Task Management (`sfltool dumpbtm`), jeśli dostępne
        for entry in btmEntries {
            let key = entry.identifier.lowercased()
            guard seenIdentifiers.insert(key).inserted else { continue }

            let status: StartupItemStatus = entry.isEnabled ? .enabled : .disabled
            items.append(
                StartupItem(
                    id: "loginItem:\(entry.identifier)",
                    label: entry.identifier,
                    displayName: entry.name,
                    vendorName: nil,
                    category: .loginItem,
                    status: status,
                    isEnabled: entry.isEnabled,
                    programPath: entry.url?.path,
                    appBundleURL: entry.url,
                    runAtLoad: true
                )
            )
        }

        // 2. Własny status MacPulse przez SMAppService.mainApp
        if includeLiveSystemQueries {
            let mainStatus = SMAppService.mainApp.status
            if mainStatus == .enabled || mainStatus == .requiresApproval {
                let bundleID = Bundle.main.bundleIdentifier ?? "com.macpulse.app"
                if seenIdentifiers.insert(bundleID.lowercased()).inserted {
                    let status: StartupItemStatus = mainStatus == .enabled ? .enabled : .requiresApproval
                    items.append(
                        StartupItem(
                            id: "loginItem:\(bundleID)",
                            label: bundleID,
                            displayName: "MacPulse",
                            vendorName: "MacPulse",
                            category: .loginItem,
                            status: status,
                            isEnabled: mainStatus == .enabled,
                            programPath: Bundle.main.bundlePath,
                            appBundleURL: Bundle.main.bundleURL,
                            runAtLoad: true
                        )
                    )
                }
            }
        }

        // 3. Wbudowane helpery LoginItems w katalogach aplikacji (`/Applications/*.app/Contents/Library/LoginItems`)
        let fm = FileManager.default
        for appsDir in applicationsURLs {
            guard let apps = try? fm.contentsOfDirectory(
                at: appsDir,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for appURL in apps where appURL.pathExtension.lowercased() == "app" {
                let loginItemsDir = appURL
                    .appendingPathComponent("Contents/Library/LoginItems", isDirectory: true)
                guard let helpers = try? fm.contentsOfDirectory(
                    at: loginItemsDir,
                    includingPropertiesForKeys: nil,
                    options: [.skipsHiddenFiles]
                ) else { continue }

                for helperURL in helpers where helperURL.pathExtension.lowercased() == "app" {
                    let bundle = Bundle(url: helperURL)
                    let bundleID = bundle?.bundleIdentifier ?? helperURL.deletingPathExtension().lastPathComponent
                    guard seenIdentifiers.insert(bundleID.lowercased()).inserted else { continue }

                    let parentAppName = appURL.deletingPathExtension().lastPathComponent
                    let helperName = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                        ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
                        ?? helperURL.deletingPathExtension().lastPathComponent

                    let isDisabled = disabledMap[bundleID] ?? false
                    let runningJob = runningMap[bundleID]

                    // Pokazujemy wbudowanego helpera tylko, jeśli jest uruchomiony lub jawnie obecny w launchctl
                    let isRunning = (runningJob?.pid ?? 0) > 0
                    let isKnownInLaunchctl = runningJob != nil || disabledMap[bundleID] != nil
                    guard isRunning || isKnownInLaunchctl else { continue }

                    let status: StartupItemStatus
                    if let pid = runningJob?.pid, pid > 0 {
                        status = .running(pid: pid)
                    } else if !isDisabled {
                        status = .enabled
                    } else {
                        status = .disabled
                    }

                    items.append(
                        StartupItem(
                            id: "loginItem:\(bundleID)",
                            label: bundleID,
                            displayName: helperName,
                            vendorName: parentAppName,
                            category: .loginItem,
                            status: status,
                            isEnabled: !isDisabled,
                            programPath: helperURL.path,
                            appBundleURL: appURL,
                            runAtLoad: true
                        )
                    )
                }
            }
        }

        return items
    }

    private static func categorySortOrder(_ category: StartupItemCategory) -> Int {
        switch category {
        case .userLaunchAgent: 0
        case .loginItem: 1
        case .systemLaunchAgent: 2
        case .systemLaunchDaemon: 3
        }
    }

    // MARK: - Process Helpers

    private static func runCommand(_ executablePath: String, arguments: [String]) -> String? {
        let result = runCommandWithStatus(executablePath, arguments: arguments)
        guard result.exitCode == 0 else { return nil }
        return result.stdout
    }

    private static func runCommandWithStatus(
        _ executablePath: String,
        arguments: [String]
    ) -> (exitCode: Int32, stdout: String, stderr: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        do {
            try process.run()
        } catch {
            return (-1, "", error.localizedDescription)
        }

        let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        let stdout = String(data: stdoutData, encoding: .utf8) ?? ""
        let stderr = (String(data: stderrData, encoding: .utf8) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return (process.terminationStatus, stdout, stderr)
    }
}
