import Foundation
import Observation

@MainActor
@Observable
public final class TimelineViewModel {
    public var selectedRange: TimelineTimeRange = .oneHour {
        didSet {
            if let current = selectedSample,
               !displayedSamples.contains(where: { $0.id == current.id }) {
                selectedSample = nil
            }
        }
    }

    public var selectedMetric: TimelineMetricFocus = .cpu
    public var selectedSample: TimelineSample?
    public private(set) var isRecording = false
    public private(set) var buffer: TimelineRingBuffer

    public let samplingInterval: Duration

    private let metricsProvider: any SystemMetricsProvider
    private let processProvider: any ProcessMonitorProvider
    private let store: TimelineStore?
    private let persistEveryNSamples: Int
    private var samplesSinceLastPersist = 0
    private var recordingTask: Task<Void, Never>?

    public init(
        metricsProvider: any SystemMetricsProvider = LiveSystemMetricsService(),
        processProvider: any ProcessMonitorProvider = LiveProcessMonitorService(enableNetworkSampling: false),
        store: TimelineStore? = TimelineStore(),
        samplingInterval: Duration = .seconds(15),
        maxSamples: Int = 5_760,
        persistEveryNSamples: Int = 4
    ) {
        self.metricsProvider = metricsProvider
        self.processProvider = processProvider
        self.store = store
        self.samplingInterval = samplingInterval
        self.persistEveryNSamples = max(persistEveryNSamples, 1)

        let restored = store?.loadSamples() ?? []
        self.buffer = TimelineRingBuffer(maxSamples: maxSamples, initialSamples: restored)
    }

    public var displayedSamples: [TimelineSample] {
        let reference = buffer.samples.last?.timestamp ?? Date()
        return buffer.samples(in: selectedRange, referenceDate: reference)
    }

    public var inspectedSample: TimelineSample? {
        selectedSample ?? displayedSamples.last
    }

    public var spikeEvents: [TimelineSpikeEvent] {
        let reference = buffer.samples.last?.timestamp ?? Date()
        return buffer.detectSpikes(for: selectedMetric, in: selectedRange, referenceDate: reference)
    }

    public var topCulprits: [TimelineCulpritSummary] {
        let reference = buffer.samples.last?.timestamp ?? Date()
        return buffer.topCulprits(for: selectedMetric, in: selectedRange, referenceDate: reference)
    }

    public var hasBatteryDischargeData: Bool {
        displayedSamples.contains(where: { $0.batteryDischargeWatts != nil })
    }

    public var peakSample: TimelineSample? {
        displayedSamples.max { lhs, rhs in
            chartValue(for: lhs) < chartValue(for: rhs)
        }
    }

    public var averageMetricValue: Double {
        let items = displayedSamples
        guard !items.isEmpty else { return 0 }
        let total = items.reduce(0.0) { $0 + chartValue(for: $1) }
        return total / Double(items.count)
    }

    public func chartValue(for sample: TimelineSample) -> Double {
        switch selectedMetric {
        case .cpu:
            sample.cpuPercent
        case .memory:
            sample.memoryPercent
        case .battery:
            if hasBatteryDischargeData {
                sample.batteryDischargeWatts ?? 0
            } else {
                sample.batteryPercent ?? 0
            }
        }
    }

    public func formatMetricValue(_ value: Double) -> String {
        switch selectedMetric {
        case .cpu, .memory:
            ByteFormatter.formatPercent(value, decimals: 0)
        case .battery:
            if hasBatteryDischargeData {
                String(format: "%.1f W", value)
            } else {
                ByteFormatter.formatPercent(value, decimals: 0)
            }
        }
    }

    public func startRecording() {
        guard recordingTask == nil else { return }
        isRecording = true
        recordingTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.recordSampleNow()
                do {
                    try await Task.sleep(for: self.samplingInterval)
                } catch {
                    break
                }
            }
            self.isRecording = false
            self.recordingTask = nil
        }
    }

    public func stopRecording() {
        recordingTask?.cancel()
        recordingTask = nil
        isRecording = false
        persistNow()
    }

    public func recordSampleNow() async {
        async let snapshotTask = metricsProvider.collectSnapshot()
        async let processesTask = processProvider.collectProcesses()

        let snapshot = await snapshotTask
        let processes = await processesTask

        let sample = Self.makeSample(from: snapshot, processes: processes)
        buffer.append(sample)

        samplesSinceLastPersist += 1
        if samplesSinceLastPersist >= persistEveryNSamples {
            samplesSinceLastPersist = 0
            persistNow()
        }
    }

    public func selectSample(near targetDate: Date) {
        let reference = buffer.samples.last?.timestamp ?? Date()
        selectedSample = buffer.nearestSample(to: targetDate, in: selectedRange, referenceDate: reference)
    }

    public func selectSpike(_ event: TimelineSpikeEvent) {
        selectedSample = displayedSamples.first(where: { $0.id == event.sampleID })
    }

    public func clearSelection() {
        selectedSample = nil
    }

    public func clearHistory() {
        buffer.clear()
        selectedSample = nil
        samplesSinceLastPersist = 0
        store?.clear()
    }

    public func persistNow() {
        guard let store else { return }
        let samples = buffer.samples
        Task.detached(priority: .utility) {
            store.saveSamples(samples)
        }
    }

    public static func makeSample(
        from snapshot: SystemSnapshot,
        processes: [ProcessEntry],
        topLimit: Int = 5
    ) -> TimelineSample {
        let topCPU = processes
            .filter { $0.cpuPercent > 0.1 }
            .sorted { $0.cpuPercent > $1.cpuPercent }
            .prefix(topLimit)
            .map {
                TimelineProcessAttribution(
                    pid: $0.pid,
                    name: $0.name,
                    bundleIdentifier: $0.bundleIdentifier,
                    cpuPercent: $0.cpuPercent,
                    memoryBytes: $0.memoryBytes,
                    isApplication: $0.isApplication
                )
            }

        let topMemory = processes
            .filter { $0.memoryBytes > 0 }
            .sorted { $0.memoryBytes > $1.memoryBytes }
            .prefix(topLimit)
            .map {
                TimelineProcessAttribution(
                    pid: $0.pid,
                    name: $0.name,
                    bundleIdentifier: $0.bundleIdentifier,
                    cpuPercent: $0.cpuPercent,
                    memoryBytes: $0.memoryBytes,
                    isApplication: $0.isApplication
                )
            }

        let dischargeWatts: Double?
        if snapshot.battery.isPresent,
           let watts = snapshot.battery.powerWatts,
           !snapshot.battery.isCharging,
           watts < 0 {
            dischargeWatts = abs(watts)
        } else {
            dischargeWatts = nil
        }

        return TimelineSample(
            timestamp: snapshot.timestamp,
            cpuPercent: snapshot.cpu.totalUsagePercent,
            memoryPercent: snapshot.memory.usagePercent,
            memoryUsedBytes: snapshot.memory.usedBytes,
            batteryPercent: snapshot.battery.isPresent ? snapshot.battery.chargePercent : nil,
            batteryDischargeWatts: dischargeWatts,
            topCPUProcesses: Array(topCPU),
            topMemoryProcesses: Array(topMemory)
        )
    }
}
