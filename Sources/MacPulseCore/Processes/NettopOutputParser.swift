import Foundation

public enum NettopOutputParser {
    /// Parses CSV output from `nettop -P -L 1 -x -J bytes_in,bytes_out`
    /// Typical line format: `,Safari.1234,1048576,204800,` or `Safari.1234,1048576,204800`
    public static func parse(_ output: String) -> [pid_t: ProcessNetworkTotals] {
        var result: [pid_t: ProcessNetworkTotals] = [:]

        for rawLine in output.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { continue }

            let columns = line.split(separator: ",", omittingEmptySubsequences: false)
                .map { $0.trimmingCharacters(in: .whitespaces) }

            for index in 0..<columns.count {
                let bytesInIndex = index + 1
                let bytesOutIndex = index + 2
                guard bytesOutIndex < columns.count else { break }

                if let pid = extractPID(from: columns[index]),
                   let bytesIn = UInt64(columns[bytesInIndex]),
                   let bytesOut = UInt64(columns[bytesOutIndex]) {
                    if let existing = result[pid] {
                        result[pid] = ProcessNetworkTotals(
                            bytesIn: existing.bytesIn &+ bytesIn,
                            bytesOut: existing.bytesOut &+ bytesOut
                        )
                    } else {
                        result[pid] = ProcessNetworkTotals(bytesIn: bytesIn, bytesOut: bytesOut)
                    }
                    break
                }
            }
        }

        return result
    }

    private static func extractPID(from token: String) -> pid_t? {
        guard let dotIndex = token.lastIndex(of: ".") else {
            return nil
        }
        let namePart = token[..<dotIndex]
        guard !namePart.isEmpty, !namePart.contains(":") else {
            return nil
        }
        let pidPart = token[token.index(after: dotIndex)...]
        guard !pidPart.isEmpty, let pidValue = pid_t(pidPart), pidValue > 0 else {
            return nil
        }
        return pidValue
    }
}
