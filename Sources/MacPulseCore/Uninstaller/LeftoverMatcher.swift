import Foundation

/// Ostrożne, czysto tekstowe dopasowanie nazw plików do aplikacji (bez dostępu do dysku).
public enum LeftoverMatcher {
    private static let strippableExtensions = [".plist", ".savedstate", ".binarycookies", ".lockfile", ".log"]

    public static func matches(
        entryName: String,
        location: LeftoverLocation,
        bundleID: String?,
        appName: String
    ) -> Bool {
        let lower = entryName.lowercased()
        let base = stripKnownExtension(lower)

        if let bundleID {
            let id = bundleID.lowercased()
            if id.contains(".") {
                if base == id || base.hasPrefix(id + ".") {
                    return true
                }
                if location == .groupContainers, base.hasSuffix("." + id) {
                    return true
                }
            }
        }

        if location.allowsExactNameMatch {
            let name = appName.trimmingCharacters(in: .whitespaces).lowercased()
            if name.count >= 3, lower == name {
                return true
            }
        }

        return false
    }

    private static func stripKnownExtension(_ lowerName: String) -> String {
        for ext in strippableExtensions where lowerName.hasSuffix(ext) {
            return String(lowerName.dropLast(ext.count))
        }
        return lowerName
    }
}
