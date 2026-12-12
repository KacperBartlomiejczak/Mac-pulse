import AppKit
import Foundation

@MainActor
final class ProcessIconCache {
    static let shared = ProcessIconCache()

    private var cache: [String: NSImage] = [:]

    private init() {}

    func icon(for executablePath: String?) -> NSImage? {
        guard let path = executablePath, !path.isEmpty else {
            return nil
        }

        if let cached = cache[path] {
            return cached
        }

        let targetPath = appBundlePath(from: path) ?? path
        let image = NSWorkspace.shared.icon(forFile: targetPath)
        image.size = NSSize(width: 24, height: 24)
        cache[path] = image
        return image
    }

    private func appBundlePath(from path: String) -> String? {
        guard let range = path.range(of: ".app") else {
            return nil
        }
        return String(path[..<range.upperBound])
    }
}
