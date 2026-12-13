import Foundation

public struct NetworkUsageStore: Sendable {
    public let fileURL: URL

    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            self.fileURL = appSupport
                .appendingPathComponent("MacPulse", isDirectory: true)
                .appendingPathComponent("network-usage-history.json", isDirectory: false)
        }
    }

    public func loadBuckets() -> [String: DailyNetworkUsageBucket] {
        guard let data = try? Data(contentsOf: fileURL) else {
            return [:]
        }
        let decoder = JSONDecoder()
        guard let decoded = try? decoder.decode([String: DailyNetworkUsageBucket].self, from: data) else {
            return [:]
        }
        return decoded
    }

    public func saveBuckets(_ buckets: [String: DailyNetworkUsageBucket]) {
        let directory = fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(buckets) else {
            return
        }
        try? data.write(to: fileURL, options: [.atomic])
    }

    public func clear() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}
