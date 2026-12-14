import Foundation

public enum StartupPlistParser {
    public static func parse(data: Data, fallbackLabel: String) -> ParsedLaunchPlist? {
        guard let rawObject = try? PropertyListSerialization.propertyList(
            from: data,
            options: [],
            format: nil
        ),
              let dict = rawObject as? [String: Any] else {
            return nil
        }

        let label = (dict["Label"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedLabel = (label?.isEmpty == false) ? label! : fallbackLabel

        let programArguments = (dict["ProgramArguments"] as? [String]) ?? []
        let explicitProgram = dict["Program"] as? String
        let programPath = explicitProgram ?? programArguments.first

        let runAtLoad = (dict["RunAtLoad"] as? Bool) ?? false

        let keepAlive: Bool
        if let keepAliveBool = dict["KeepAlive"] as? Bool {
            keepAlive = keepAliveBool
        } else if let keepAliveDict = dict["KeepAlive"] as? [String: Any] {
            keepAlive = !keepAliveDict.isEmpty
        } else {
            keepAlive = false
        }

        let disabledInPlist = (dict["Disabled"] as? Bool) ?? false
        let startInterval = dict["StartInterval"] as? Int

        let associatedBundleIdentifiers: [String]
        if let single = dict["AssociatedBundleIdentifiers"] as? String {
            associatedBundleIdentifiers = [single]
        } else if let list = dict["AssociatedBundleIdentifiers"] as? [String] {
            associatedBundleIdentifiers = list
        } else {
            associatedBundleIdentifiers = []
        }

        return ParsedLaunchPlist(
            label: resolvedLabel,
            programPath: programPath,
            programArguments: programArguments,
            runAtLoad: runAtLoad,
            keepAlive: keepAlive,
            disabledInPlist: disabledInPlist,
            startInterval: startInterval,
            associatedBundleIdentifiers: associatedBundleIdentifiers
        )
    }

    /// Zamienia techniczny identyfikator (np. `com.google.keystone.agent` lub `homebrew.mxcl.postgresql`)
    /// na przyjazną nazwę wyświetlaną i opcjonalnego dostawcę.
    public static func deriveNames(label: String, programPath: String?) -> (displayName: String, vendorName: String?) {
        if let appBundleName = extractAppName(from: programPath) {
            let vendor = deriveVendor(from: label)
            return (appBundleName, vendor)
        }

        let components = label
            .split(separator: ".")
            .map(String.init)
            .filter { !$0.isEmpty }

        guard components.count >= 2 else {
            return (beautifyToken(label), nil)
        }

        let reverseDNSPrefixes: Set<String> = ["com", "org", "net", "io", "dev", "app", "me", "co", "ai", "edu", "gov"]
        let firstLower = components[0].lowercased()

        if reverseDNSPrefixes.contains(firstLower), components.count >= 3 {
            let vendor = beautifyToken(components[1])
            let remainder = components.dropFirst(2)
                .map { beautifyToken($0) }
                .joined(separator: " ")
            let displayName = remainder.lowercased().hasPrefix(vendor.lowercased())
                ? remainder
                : "\(vendor) \(remainder)"
            return (displayName, vendor)
        }

        if firstLower == "homebrew", components.count >= 3 {
            let service = components.dropFirst(2).map { beautifyToken($0) }.joined(separator: " ")
            return (service, "Homebrew")
        }

        let vendor = beautifyToken(components[0])
        let remainder = components.dropFirst().map { beautifyToken($0) }.joined(separator: " ")
        return (remainder.isEmpty ? vendor : "\(vendor) \(remainder)", vendor)
    }

    public static func extractAppBundleURL(from programPath: String?) -> URL? {
        guard let programPath, !programPath.isEmpty else { return nil }
        let components = programPath.split(separator: "/", omittingEmptySubsequences: false)
        var currentPath = ""
        for component in components {
            if component.isEmpty {
                continue
            }
            currentPath += "/\(component)"
            if component.hasSuffix(".app") {
                return URL(fileURLWithPath: currentPath)
            }
        }
        return nil
    }

    private static func extractAppName(from programPath: String?) -> String? {
        guard let appURL = extractAppBundleURL(from: programPath) else { return nil }
        let name = appURL.deletingPathExtension().lastPathComponent
        return name.isEmpty ? nil : name
    }

    private static func deriveVendor(from label: String) -> String? {
        let components = label.split(separator: ".").map(String.init)
        guard components.count >= 2 else { return nil }
        let reverseDNSPrefixes: Set<String> = ["com", "org", "net", "io", "dev", "app", "me", "co", "ai"]
        if reverseDNSPrefixes.contains(components[0].lowercased()) {
            return beautifyToken(components[1])
        }
        if components[0].lowercased() == "homebrew" {
            return "Homebrew"
        }
        return beautifyToken(components[0])
    }

    private static func beautifyToken(_ raw: String) -> String {
        let replaced = raw
            .replacingOccurrences(of: "-", with: " ")
            .replacingOccurrences(of: "_", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !replaced.isEmpty else { return raw }

        return replaced
            .split(separator: " ")
            .map { word in
                let stringWord = String(word)
                if stringWord.count <= 3 && stringWord == stringWord.uppercased() {
                    return stringWord
                }
                return stringWord.prefix(1).uppercased() + stringWord.dropFirst()
            }
            .joined(separator: " ")
    }
}
