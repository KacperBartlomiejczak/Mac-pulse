import Foundation
import WidgetKit

public final class SharedWidgetSnapshotStore: Sendable {
    public static let appGroupIdentifier = "group.com.macpulse.shared"
    private static let fileName = "macpulse-widget-snapshot.json"

    private let storageURL: URL?

    public init(storageURL: URL? = nil) {
        if let storageURL {
            self.storageURL = storageURL
        } else if let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: Self.appGroupIdentifier
        ) {
            self.storageURL = container.appendingPathComponent(Self.fileName)
        } else {
            self.storageURL = nil
        }
    }

    public func save(_ snapshot: SystemSnapshot) {
        guard let storageURL else { return }
        let payload = SharedWidgetSnapshot(from: snapshot)
        guard let data = try? JSONEncoder().encode(payload) else { return }
        try? data.write(to: storageURL, options: .atomic)
    }

    public func load(maxAge: TimeInterval = 30) -> SystemSnapshot? {
        guard let storageURL,
              let data = try? Data(contentsOf: storageURL),
              let payload = try? JSONDecoder().decode(SharedWidgetSnapshot.self, from: data) else {
            return nil
        }
        guard abs(Date().timeIntervalSince(payload.timestamp)) <= maxAge else {
            return nil
        }
        return payload.systemSnapshot
    }

    public func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
