import AppKit
import Foundation

@MainActor
public final class DiskItemIconCache {
    public static let shared = DiskItemIconCache()

    private var cache: [String: NSImage] = [:]

    private init() {}

    public func icon(for path: String) -> NSImage {
        if let cached = cache[path] {
            return cached
        }
        let icon = NSWorkspace.shared.icon(forFile: path)
        icon.size = NSSize(width: 24, height: 24)
        cache[path] = icon
        return icon
    }
}
