import Foundation

public struct TimelineRingBuffer: Sendable, Equatable {
    public let maxSamples: Int
    public let maxAgeSeconds: TimeInterval
    public private(set) var samples: [TimelineSample]

    public init(
        maxSamples: Int = 5_760,
        maxAgeSeconds: TimeInterval = TimelineTimeRange.twentyFourHours.durationSeconds,
        initialSamples: [TimelineSample] = []
    ) {
        self.maxSamples = max(maxSamples, 1)
        self.maxAgeSeconds = max(maxAgeSeconds, 60)
        self.samples = []
        for sample in initialSamples.sorted(by: { $0.timestamp < $1.timestamp }) {
            append(sample)
        }
    }

    public mutating func append(_ sample: TimelineSample) {
        samples.append(sample)
        prune(referenceDate: sample.timestamp)
    }

    public mutating func prune(referenceDate: Date) {
        let cutoff = referenceDate.addingTimeInterval(-maxAgeSeconds)
        if let firstValidIndex = samples.firstIndex(where: { $0.timestamp >= cutoff }) {
            if firstValidIndex > 0 {
                samples.removeFirst(firstValidIndex)
            }
        } else {
            samples.removeAll(keepingCapacity: true)
        }

        if samples.count > maxSamples {
            samples.removeFirst(samples.count - maxSamples)
        }
    }

    public mutating func clear() {
        samples.removeAll(keepingCapacity: false)
    }

    public func samples(
        in range: TimelineTimeRange,
        referenceDate: Date = Date()
    ) -> [TimelineSample] {
        let cutoff = referenceDate.addingTimeInterval(-range.durationSeconds)
        return samples.filter { $0.timestamp >= cutoff }
    }

    public func nearestSample(
        to targetDate: Date,
        in range: TimelineTimeRange,
        referenceDate: Date = Date()
    ) -> TimelineSample? {
        let window = samples(in: range, referenceDate: referenceDate)
        return window.min { lhs, rhs in
            abs(lhs.timestamp.timeIntervalSince(targetDate)) < abs(rhs.timestamp.timeIntervalSince(targetDate))
        }
    }

    public func detectSpikes(
        for focus: TimelineMetricFocus,
        in range: TimelineTimeRange,
        referenceDate: Date = Date(),
        limit: Int = 12
    ) -> [TimelineSpikeEvent] {
        let window = samples(in: range, referenceDate: referenceDate)
        let threshold = focus.spikeThreshold
        var events: [TimelineSpikeEvent] = []

        var activePeakSample: TimelineSample?
        var activePeakValue: Double = 0

        func flushActivePeak() {
            guard let peakSample = activePeakSample else { return }
            let culprit = peakSample.topProcesses(for: focus).first
            let culpritFormatted: String? = culprit.map { proc in
                switch focus {
                case .cpu, .battery:
                    ByteFormatter.formatPercent(proc.cpuPercent, decimals: 0)
                case .memory:
                    ByteFormatter.formatBytes(proc.memoryBytes)
                }
            }
            events.append(
                TimelineSpikeEvent(
                    sampleID: peakSample.id,
                    timestamp: peakSample.timestamp,
                    focus: focus,
                    peakValue: activePeakValue,
                    culpritName: culprit?.name,
                    culpritValue: culpritFormatted
                )
            )
            activePeakSample = nil
            activePeakValue = 0
        }

        for sample in window {
            let value: Double
            if focus == .battery {
                guard let dischargeWatts = sample.batteryDischargeWatts else {
                    flushActivePeak()
                    continue
                }
                value = dischargeWatts
            } else {
                value = sample.value(for: focus)
            }

            if value >= threshold {
                if activePeakSample == nil || value > activePeakValue {
                    activePeakSample = sample
                    activePeakValue = value
                }
            } else {
                flushActivePeak()
            }
        }
        flushActivePeak()

        return Array(events.reversed().prefix(limit))
    }

    public func topCulprits(
        for focus: TimelineMetricFocus,
        in range: TimelineTimeRange,
        referenceDate: Date = Date(),
        limit: Int = 6
    ) -> [TimelineCulpritSummary] {
        struct Accumulator {
            var peakCPU: Double = 0
            var totalCPU: Double = 0
            var peakMemory: UInt64 = 0
            var count: Int = 0
            var lastSeen: Date = .distantPast
        }

        let window = samples(in: range, referenceDate: referenceDate)
        var map: [String: Accumulator] = [:]

        for sample in window {
            let candidates = sample.topProcesses(for: focus)
            for proc in candidates {
                var acc = map[proc.name] ?? Accumulator()
                acc.peakCPU = max(acc.peakCPU, proc.cpuPercent)
                acc.totalCPU += proc.cpuPercent
                acc.peakMemory = max(acc.peakMemory, proc.memoryBytes)
                acc.count += 1
                if sample.timestamp > acc.lastSeen {
                    acc.lastSeen = sample.timestamp
                }
                map[proc.name] = acc
            }
        }

        let summaries = map.map { name, acc in
            TimelineCulpritSummary(
                name: name,
                peakCPUPercent: acc.peakCPU,
                averageCPUPercent: acc.count > 0 ? acc.totalCPU / Double(acc.count) : 0,
                peakMemoryBytes: acc.peakMemory,
                occurrences: acc.count,
                lastSeen: acc.lastSeen
            )
        }

        let sorted = summaries.sorted { lhs, rhs in
            switch focus {
            case .cpu, .battery:
                if lhs.peakCPUPercent != rhs.peakCPUPercent {
                    return lhs.peakCPUPercent > rhs.peakCPUPercent
                }
                return lhs.averageCPUPercent > rhs.averageCPUPercent
            case .memory:
                if lhs.peakMemoryBytes != rhs.peakMemoryBytes {
                    return lhs.peakMemoryBytes > rhs.peakMemoryBytes
                }
                return lhs.occurrences > rhs.occurrences
            }
        }

        return Array(sorted.prefix(limit))
    }
}
