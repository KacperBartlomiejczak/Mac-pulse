import Foundation
import MacPulseCore
import WidgetKit

struct MacPulseTimelineProvider: TimelineProvider {
    private let sharedStore = SharedWidgetSnapshotStore()

    func placeholder(in context: Context) -> MacPulseWidgetEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (MacPulseWidgetEntry) -> Void) {
        if context.isPreview {
            completion(.placeholder)
            return
        }

        Task {
            let snapshot = await loadFreshSnapshot()
            completion(MacPulseWidgetEntry(date: Date(), snapshot: snapshot))
        }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<MacPulseWidgetEntry>) -> Void) {
        Task {
            let snapshot = await loadFreshSnapshot()
            let now = Date()
            let entry = MacPulseWidgetEntry(date: now, snapshot: snapshot)
            let nextUpdate = Calendar.current.date(byAdding: .minute, value: 1, to: now) ?? now.addingTimeInterval(60)
            completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
        }
    }

    private func loadFreshSnapshot() async -> SystemSnapshot {
        if let cached = sharedStore.load(maxAge: 15) {
            return cached
        }

        let service = LiveSystemMetricsService()
        _ = await service.collectSnapshot()
        try? await Task.sleep(for: .milliseconds(250))
        return await service.collectSnapshot()
    }
}
