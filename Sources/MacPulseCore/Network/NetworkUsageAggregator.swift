import Foundation

public struct NetworkUsageAggregator: Sendable {
    public private(set) var buckets: [String: DailyNetworkUsageBucket]
    private var previousByPID: [pid_t: ProcessNetworkSample] = [:]
    public let maxRetentionDays: Int

    public init(
        buckets: [String: DailyNetworkUsageBucket] = [:],
        maxRetentionDays: Int = 90
    ) {
        self.buckets = buckets
        self.maxRetentionDays = max(maxRetentionDays, 31)
    }

    public static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 1970
        let month = components.month ?? 1
        let day = components.day ?? 1
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    public static func monthPrefix(for date: Date, calendar: Calendar = .current) -> String {
        let components = calendar.dateComponents([.year, .month], from: date)
        let year = components.year ?? 1970
        let month = components.month ?? 1
        return String(format: "%04d-%02d-", year, month)
    }

    /// Ingests cumulative per-process network counters and accumulates deltas into today's bucket.
    /// Returns `true` when at least one byte of new traffic was recorded.
    @discardableResult
    public mutating func ingest(
        samples: [ProcessNetworkSample],
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> Bool {
        let key = Self.dayKey(for: date, calendar: calendar)
        var bucket = buckets[key] ?? DailyNetworkUsageBucket(dayKey: key)
        var recordedAnyDelta = false
        var nextPrevious: [pid_t: ProcessNetworkSample] = [:]
        nextPrevious.reserveCapacity(samples.count)

        for sample in samples {
            nextPrevious[sample.pid] = sample

            guard let previous = previousByPID[sample.pid], previous.appName == sample.appName else {
                // Establish baseline for newly observed PIDs without counting pre-launch traffic.
                continue
            }

            let deltaIn = sample.bytesIn >= previous.bytesIn ? sample.bytesIn - previous.bytesIn : 0
            let deltaOut = sample.bytesOut >= previous.bytesOut ? sample.bytesOut - previous.bytesOut : 0

            guard deltaIn > 0 || deltaOut > 0 else { continue }
            recordedAnyDelta = true

            var record = bucket.apps[sample.appName] ?? AppNetworkUsageRecord(
                appName: sample.appName,
                appPath: sample.appPath
            )
            record.bytesIn = record.bytesIn &+ deltaIn
            record.bytesOut = record.bytesOut &+ deltaOut
            if record.appPath == nil, let path = sample.appPath {
                record.appPath = path
            }
            bucket.apps[sample.appName] = record
        }

        previousByPID = nextPrevious

        if recordedAnyDelta {
            buckets[key] = bucket
            pruneOldBuckets(referenceDate: date, calendar: calendar)
        }

        return recordedAnyDelta
    }

    public func summary(
        for period: NetworkUsagePeriod,
        at date: Date = Date(),
        calendar: Calendar = .current
    ) -> NetworkUsageSummary {
        let matchingBuckets: [DailyNetworkUsageBucket]
        switch period {
        case .today:
            let key = Self.dayKey(for: date, calendar: calendar)
            matchingBuckets = buckets[key].map { [$0] } ?? []
        case .thisMonth:
            let prefix = Self.monthPrefix(for: date, calendar: calendar)
            matchingBuckets = buckets
                .filter { $0.key.hasPrefix(prefix) }
                .map(\.value)
        }

        guard !matchingBuckets.isEmpty else {
            return .empty(for: period)
        }

        var mergedApps: [String: AppNetworkUsageRecord] = [:]
        var totalIn: UInt64 = 0
        var totalOut: UInt64 = 0

        for bucket in matchingBuckets {
            for record in bucket.apps.values where record.totalBytes > 0 {
                totalIn = totalIn &+ record.bytesIn
                totalOut = totalOut &+ record.bytesOut

                if var existing = mergedApps[record.appName] {
                    existing.bytesIn = existing.bytesIn &+ record.bytesIn
                    existing.bytesOut = existing.bytesOut &+ record.bytesOut
                    if existing.appPath == nil {
                        existing.appPath = record.appPath
                    }
                    mergedApps[record.appName] = existing
                } else {
                    mergedApps[record.appName] = record
                }
            }
        }

        let sortedApps = mergedApps.values.sorted { lhs, rhs in
            if lhs.totalBytes != rhs.totalBytes {
                return lhs.totalBytes > rhs.totalBytes
            }
            return lhs.appName.localizedCaseInsensitiveCompare(rhs.appName) == .orderedAscending
        }

        return NetworkUsageSummary(
            period: period,
            totalBytesIn: totalIn,
            totalBytesOut: totalOut,
            apps: sortedApps,
            activeDaysCount: matchingBuckets.count
        )
    }

    public mutating func resetAll() {
        buckets.removeAll()
        previousByPID.removeAll()
    }

    public mutating func pruneOldBuckets(referenceDate: Date, calendar: Calendar = .current) {
        guard let cutoffDate = calendar.date(byAdding: .day, value: -maxRetentionDays, to: referenceDate) else {
            return
        }
        let cutoffKey = Self.dayKey(for: cutoffDate, calendar: calendar)
        buckets = buckets.filter { $0.key >= cutoffKey }
    }
}
