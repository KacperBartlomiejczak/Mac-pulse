import Foundation
import Testing
@testable import MacPulseCore

@Suite("Network Usage Daily & Monthly Stats")
struct NetworkUsageStatsTests {
    private var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return calendar
    }

    private func makeDate(year: Int, month: Int, day: Int, hour: Int = 12) -> Date {
        let components = DateComponents(year: year, month: month, day: day, hour: hour)
        return utcCalendar.date(from: components) ?? Date()
    }

    @Test("Aggregator establishes baseline on first sample and accumulates deltas across PIDs of the same app")
    func accumulatesDeltasPerApp() {
        var aggregator = NetworkUsageAggregator()
        let today = makeDate(year: 2026, month: 12, day: 14)

        // First sample establishes baseline without counting pre-existing cumulative counters
        let recordedInitial = aggregator.ingest(
            samples: [
                ProcessNetworkSample(pid: 10, appName: "Chrome", appPath: "/Applications/Google Chrome.app", bytesIn: 500_000, bytesOut: 100_000),
                ProcessNetworkSample(pid: 11, appName: "Chrome", appPath: "/Applications/Google Chrome.app", bytesIn: 200_000, bytesOut: 50_000),
                ProcessNetworkSample(pid: 20, appName: "Safari", appPath: "/Applications/Safari.app", bytesIn: 100_000, bytesOut: 20_000)
            ],
            at: today,
            calendar: utcCalendar
        )
        #expect(recordedInitial == false)
        #expect(aggregator.summary(for: .today, at: today, calendar: utcCalendar).totalBytes == 0)

        // Second sample adds deltas; Chrome has 2 PIDs merged under "Chrome"
        let recordedSecond = aggregator.ingest(
            samples: [
                ProcessNetworkSample(pid: 10, appName: "Chrome", appPath: "/Applications/Google Chrome.app", bytesIn: 1_500_000, bytesOut: 300_000), // +1MB in, +200KB out
                ProcessNetworkSample(pid: 11, appName: "Chrome", appPath: "/Applications/Google Chrome.app", bytesIn: 700_000, bytesOut: 150_000),   // +500KB in, +100KB out
                ProcessNetworkSample(pid: 20, appName: "Safari", appPath: "/Applications/Safari.app", bytesIn: 400_000, bytesOut: 70_000)            // +300KB in, +50KB out
            ],
            at: today,
            calendar: utcCalendar
        )
        #expect(recordedSecond == true)

        let summary = aggregator.summary(for: .today, at: today, calendar: utcCalendar)
        #expect(summary.totalBytesIn == 1_800_000)
        #expect(summary.totalBytesOut == 350_000)
        #expect(summary.apps.count == 2)
        #expect(summary.apps[0].appName == "Chrome")
        #expect(summary.apps[0].bytesIn == 1_500_000)
        #expect(summary.apps[0].bytesOut == 300_000)
        #expect(summary.apps[1].appName == "Safari")
        #expect(summary.apps[1].bytesIn == 300_000)
        #expect(summary.apps[1].bytesOut == 50_000)

        // Counter reset / wrap does not underflow or corrupt totals
        let recordedReset = aggregator.ingest(
            samples: [
                ProcessNetworkSample(pid: 10, appName: "Chrome", bytesIn: 100, bytesOut: 50)
            ],
            at: today,
            calendar: utcCalendar
        )
        #expect(recordedReset == false)
        #expect(aggregator.summary(for: .today, at: today, calendar: utcCalendar).totalBytesIn == 1_800_000)
    }

    @Test("Aggregator separates today vs thisMonth and prunes buckets older than retention")
    func aggregatesDailyAndMonthlyPeriods() {
        let novBucket = DailyNetworkUsageBucket(
            dayKey: "2026-11-28",
            apps: ["Xcode": AppNetworkUsageRecord(appName: "Xcode", bytesIn: 5_000_000_000, bytesOut: 100_000)]
        )
        let dec10Bucket = DailyNetworkUsageBucket(
            dayKey: "2026-12-10",
            apps: [
                "Safari": AppNetworkUsageRecord(appName: "Safari", bytesIn: 1_000_000, bytesOut: 200_000),
                "Slack": AppNetworkUsageRecord(appName: "Slack", bytesIn: 400_000, bytesOut: 100_000)
            ]
        )
        let dec14Bucket = DailyNetworkUsageBucket(
            dayKey: "2026-12-14",
            apps: [
                "Safari": AppNetworkUsageRecord(appName: "Safari", bytesIn: 500_000, bytesOut: 50_000)
            ]
        )
        let oldBucket = DailyNetworkUsageBucket(
            dayKey: "2026-01-01",
            apps: ["Legacy": AppNetworkUsageRecord(appName: "Legacy", bytesIn: 9_999, bytesOut: 0)]
        )

        var aggregator = NetworkUsageAggregator(
            buckets: [
                novBucket.dayKey: novBucket,
                dec10Bucket.dayKey: dec10Bucket,
                dec14Bucket.dayKey: dec14Bucket,
                oldBucket.dayKey: oldBucket
            ],
            maxRetentionDays: 90
        )

        let dec14 = makeDate(year: 2026, month: 12, day: 14)

        let todaySummary = aggregator.summary(for: .today, at: dec14, calendar: utcCalendar)
        #expect(todaySummary.totalBytesIn == 500_000)
        #expect(todaySummary.totalBytesOut == 50_000)
        #expect(todaySummary.apps.count == 1)
        #expect(todaySummary.activeDaysCount == 1)

        let monthSummary = aggregator.summary(for: .thisMonth, at: dec14, calendar: utcCalendar)
        #expect(monthSummary.totalBytesIn == 1_900_000)
        #expect(monthSummary.totalBytesOut == 350_000)
        #expect(monthSummary.apps.map(\.appName) == ["Safari", "Slack"])
        #expect(monthSummary.apps[0].bytesIn == 1_500_000)
        #expect(monthSummary.activeDaysCount == 2)

        aggregator.pruneOldBuckets(referenceDate: dec14, calendar: utcCalendar)
        #expect(aggregator.buckets["2026-01-01"] == nil)
        #expect(aggregator.buckets["2026-12-14"] != nil)
    }

    @Test("NetworkUsageStore persists and reloads buckets via JSON and clears cleanly")
    func persistsBucketsRoundTrip() {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("macpulse-usage-test-\(UUID().uuidString)", isDirectory: true)
        let fileURL = tempDir.appendingPathComponent("usage.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = NetworkUsageStore(fileURL: fileURL)
        let buckets: [String: DailyNetworkUsageBucket] = [
            "2026-12-14": DailyNetworkUsageBucket(
                dayKey: "2026-12-14",
                apps: [
                    "Spotify": AppNetworkUsageRecord(appName: "Spotify", appPath: "/Applications/Spotify.app", bytesIn: 42_000_000, bytesOut: 1_200_000)
                ]
            )
        ]

        store.saveBuckets(buckets)
        let loaded = store.loadBuckets()
        #expect(loaded == buckets)

        store.clear()
        #expect(store.loadBuckets().isEmpty)
    }

    @Test("NetworkMonitorViewModel samples transfer, filters apps, persists history, and resets")
    @MainActor
    func viewModelSamplesFiltersAndResets() async {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("macpulse-vm-usage-\(UUID().uuidString)", isDirectory: true)
        let fileURL = tempDir.appendingPathComponent("usage.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let provider = SteppingNetworkUsageProvider(
            steps: [
                [
                    ProcessNetworkSample(pid: 1, appName: "Arc", bytesIn: 100, bytesOut: 50),
                    ProcessNetworkSample(pid: 2, appName: "Docker", bytesIn: 200, bytesOut: 100)
                ],
                [
                    ProcessNetworkSample(pid: 1, appName: "Arc", bytesIn: 1_100, bytesOut: 250),
                    ProcessNetworkSample(pid: 2, appName: "Docker", bytesIn: 5_200, bytesOut: 600)
                ]
            ]
        )
        let store = NetworkUsageStore(fileURL: fileURL)
        let viewModel = NetworkMonitorViewModel(provider: provider, usageStore: store)

        let now = Date()
        await viewModel.sampleNetworkUsageOnce(at: now)
        await viewModel.sampleNetworkUsageOnce(at: now)

        #expect(viewModel.usageSummary.totalBytesIn == 6_000)
        #expect(viewModel.usageSummary.totalBytesOut == 700)
        #expect(viewModel.usageSummary.apps.map(\.appName) == ["Docker", "Arc"])

        viewModel.usageSearchQuery = "arc"
        #expect(viewModel.filteredUsageApps.map(\.appName) == ["Arc"])

        // Reloading into a fresh ViewModel restores persisted buckets
        let reloaded = NetworkMonitorViewModel(provider: provider, usageStore: store)
        #expect(reloaded.usageSummary.totalBytesIn == 6_000)

        viewModel.resetUsageHistory()
        #expect(viewModel.usageSummary.totalBytes == 0)
        #expect(store.loadBuckets().isEmpty)
    }
}

private actor SteppingNetworkUsageProvider: NetworkMonitorProviding {
    private let steps: [[ProcessNetworkSample]]
    private var index = 0

    init(steps: [[ProcessNetworkSample]]) {
        self.steps = steps
    }

    func collectConnections() async -> [NetworkConnectionEntry] { [] }
    func collectWiFiStatus() async -> WiFiStatusInfo { .disconnected }
    func fetchPublicIP() async -> String? { nil }

    func collectProcessNetworkSamples() async -> [ProcessNetworkSample] {
        guard !steps.isEmpty else { return [] }
        let current = steps[min(index, steps.count - 1)]
        index += 1
        return current
    }
}
