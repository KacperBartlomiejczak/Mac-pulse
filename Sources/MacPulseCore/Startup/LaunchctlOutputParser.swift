import Foundation

public enum LaunchctlOutputParser {
    /// Parsuje wynik `launchctl print-disabled gui/<uid>`.
    /// Zwraca słownik `label -> isDisabled` (true = wyłączony, false = włączony).
    public static func parsePrintDisabled(_ output: String) -> [String: Bool] {
        var result: [String: Bool] = [:]

        for rawLine in output.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let arrowRange = line.range(of: "=>") else { continue }

            let leftSide = line[..<arrowRange.lowerBound]
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .trimmingCharacters(in: CharacterSet(charactersIn: "\""))
            let rightSide = line[arrowRange.upperBound...]
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()

            guard !leftSide.isEmpty else { continue }

            switch rightSide {
            case "disabled", "true":
                result[leftSide] = true
            case "enabled", "false":
                result[leftSide] = false
            default:
                continue
            }
        }

        return result
    }

    /// Parsuje wynik `launchctl list` (kolumny rozdzielone tabulatorem: PID, Status, Label).
    public static func parseLaunchctlList(_ output: String) -> [String: LaunchctlJobState] {
        var result: [String: LaunchctlJobState] = [:]

        for rawLine in output.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { continue }
            if line.hasPrefix("PID") { continue }

            let columns = line.split(separator: "\t", maxSplits: 2, omittingEmptySubsequences: true)
            let parts: [Substring]
            if columns.count == 3 {
                parts = columns
            } else {
                parts = line.split(maxSplits: 2, omittingEmptySubsequences: true, whereSeparator: { $0 == " " || $0 == "\t" })
            }

            guard parts.count == 3 else { continue }

            let pidString = String(parts[0])
            let statusString = String(parts[1])
            let label = String(parts[2]).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !label.isEmpty else { continue }

            let pid: Int32? = (pidString == "-") ? nil : Int32(pidString)
            let exitStatus = Int(statusString) ?? 0
            result[label] = LaunchctlJobState(pid: pid, lastExitStatus: exitStatus, label: label)
        }

        return result
    }

    /// Best-effort parser dla wyniku `sfltool dumpbtm` (macOS 13+).
    /// Wyciąga wyłącznie aplikacje logowania użytkownika (Login Items) z pominięciem agentów/demonów.
    public static func parseSfltoolDumpBTM(_ output: String) -> [BTMLoginItemEntry] {
        var entries: [BTMLoginItemEntry] = []
        var currentName: String?
        var currentIdentifier: String?
        var currentURL: URL?
        var currentType: String?
        var currentDisposition: String?

        func flushCurrent() {
            defer {
                currentName = nil
                currentIdentifier = nil
                currentURL = nil
                currentType = nil
                currentDisposition = nil
            }

            guard let type = currentType?.lowercased(),
                  type.contains("login item") || type.contains("app") else {
                return
            }

            // Pomijamy elementy systemowe Apple
            if let identifier = currentIdentifier?.lowercased(), identifier.hasPrefix("com.apple.") {
                return
            }

            let resolvedName: String
            if let name = currentName, !name.isEmpty {
                resolvedName = name
            } else if let url = currentURL {
                resolvedName = url.deletingPathExtension().lastPathComponent
            } else if let identifier = currentIdentifier, !identifier.isEmpty {
                resolvedName = identifier
            } else {
                return
            }

            let identifier = currentIdentifier ?? currentURL?.path ?? resolvedName
            let disposition = (currentDisposition ?? "").lowercased()
            let isEnabled = disposition.contains("enabled") && !disposition.contains("disabled")

            entries.append(
                BTMLoginItemEntry(
                    name: resolvedName,
                    identifier: identifier,
                    url: currentURL,
                    isEnabled: isEnabled,
                    isAppLoginItem: true
                )
            )
        }

        for rawLine in output.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.hasPrefix("#") && line.contains(":") {
                flushCurrent()
                continue
            }

            if let value = extractValue(from: line, prefix: "Name:") {
                currentName = value
            } else if let value = extractValue(from: line, prefix: "Identifier:") {
                currentIdentifier = value
            } else if let value = extractValue(from: line, prefix: "URL:") {
                if let url = URL(string: value), url.isFileURL {
                    currentURL = url
                } else if value.hasPrefix("/") {
                    currentURL = URL(fileURLWithPath: value)
                }
            } else if let value = extractValue(from: line, prefix: "Type:") {
                currentType = value
            } else if let value = extractValue(from: line, prefix: "Disposition:") {
                currentDisposition = value
            }
        }
        flushCurrent()

        return entries
    }

    private static func extractValue(from line: String, prefix: String) -> String? {
        guard line.hasPrefix(prefix) else { return nil }
        let value = line.dropFirst(prefix.count).trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}
