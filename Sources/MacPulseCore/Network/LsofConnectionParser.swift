import Foundation

public enum LsofConnectionParser {
    /// Parses machine-readable `lsof -i -n -P -F pcnPtT` output into deduplicated connection entries.
    public static func parse(_ output: String) -> [NetworkConnectionEntry] {
        var results: [NetworkConnectionEntry] = []
        var seenIDs: Set<String> = []

        var currentPID: pid_t?
        var currentCommand: String = ""

        var fdProtocol: NetworkProtocolKind?
        var fdName: String?
        var fdState: NetworkConnectionState?

        func flushFD() {
            defer {
                fdProtocol = nil
                fdName = nil
                fdState = nil
            }
            guard let pid = currentPID,
                  !currentCommand.isEmpty,
                  let proto = fdProtocol,
                  let rawName = fdName,
                  !rawName.isEmpty else {
                return
            }

            let parsedEndpoints = parseEndpoints(rawName)
            let state = fdState ?? (proto == .udp ? .other : .other)

            let entry = NetworkConnectionEntry(
                pid: pid,
                processName: currentCommand,
                protocolKind: proto,
                localAddress: parsedEndpoints.localHost,
                localPort: parsedEndpoints.localPort,
                remoteHost: parsedEndpoints.remoteHost,
                remotePort: parsedEndpoints.remotePort,
                state: state
            )

            if seenIDs.insert(entry.id).inserted {
                results.append(entry)
            }
        }

        for rawLine in output.split(whereSeparator: \.isNewline) {
            guard let field = rawLine.first else { continue }
            let value = String(rawLine.dropFirst())

            switch field {
            case "p":
                flushFD()
                currentPID = pid_t(value)
                currentCommand = ""
            case "c":
                currentCommand = value.trimmingCharacters(in: .whitespacesAndNewlines)
            case "f":
                flushFD()
            case "P":
                if fdName != nil {
                    flushFD()
                }
                fdProtocol = NetworkProtocolKind(rawToken: value)
            case "n":
                fdName = value.trimmingCharacters(in: .whitespacesAndNewlines)
            case "T":
                if value.hasPrefix("ST=") {
                    let stateToken = String(value.dropFirst(3))
                    fdState = NetworkConnectionState(rawToken: stateToken)
                }
            default:
                continue
            }
        }

        flushFD()

        return results.sorted { lhs, rhs in
            if lhs.state == .established && rhs.state != .established { return true }
            if lhs.state != .established && rhs.state == .established { return false }
            let nameCompare = lhs.processName.localizedCaseInsensitiveCompare(rhs.processName)
            if nameCompare != .orderedSame {
                return nameCompare == .orderedAscending
            }
            return (lhs.remotePort ?? lhs.localPort ?? 0) < (rhs.remotePort ?? rhs.localPort ?? 0)
        }
    }

    private static func parseEndpoints(
        _ raw: String
    ) -> (localHost: String, localPort: Int?, remoteHost: String, remotePort: Int?) {
        if let arrowRange = raw.range(of: "->") {
            let localPart = String(raw[..<arrowRange.lowerBound])
            let remotePart = String(raw[arrowRange.upperBound...])
            let local = splitHostPort(localPart)
            let remote = splitHostPort(remotePart)
            return (local.host, local.port, remote.host, remote.port)
        } else {
            let local = splitHostPort(raw)
            return (local.host, local.port, "", nil)
        }
    }

    private static func splitHostPort(_ endpoint: String) -> (host: String, port: Int?) {
        let trimmed = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return ("", nil) }

        // IPv6 bracketed format: [::1]:443 or [fe80::1]:5353
        if trimmed.hasPrefix("["), let closing = trimmed.lastIndex(of: "]") {
            let host = String(trimmed[trimmed.index(after: trimmed.startIndex)..<closing])
            let afterBracket = trimmed.index(after: closing)
            if afterBracket < trimmed.endIndex, trimmed[afterBracket] == ":" {
                let portStr = String(trimmed[trimmed.index(after: afterBracket)...])
                return (host, Int(portStr))
            }
            return (host, nil)
        }

        // Standard IPv4 / wildcard format: 192.168.1.5:54321 or *:443
        if let colon = trimmed.lastIndex(of: ":") {
            let host = String(trimmed[..<colon])
            let portStr = String(trimmed[trimmed.index(after: colon)...])
            return (host, Int(portStr))
        }

        return (trimmed, nil)
    }
}
