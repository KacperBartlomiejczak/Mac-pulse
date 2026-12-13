import Foundation
import Observation

@MainActor
@Observable
public final class DashboardViewModel {
    public private(set) var latestSnapshot: SystemSnapshot?
    public private(set) var history: [SystemSnapshot] = []
    public private(set) var isMonitoring = false

    public let maxHistoryCount: Int
    public let refreshInterval: Duration

    private let metricsProvider: any SystemMetricsProvider
    private var monitoringTask: Task<Void, Never>?

    public init(
        metricsProvider: any SystemMetricsProvider,
        refreshInterval: Duration = .seconds(1),
        maxHistoryCount: Int = 60
    ) {
        self.metricsProvider = metricsProvider
        self.refreshInterval = refreshInterval
        self.maxHistoryCount = max(maxHistoryCount, 1)
    }

    public func refreshOnce() async {
        let snapshot = await metricsProvider.collectSnapshot()
        latestSnapshot = snapshot
        history.append(snapshot)
        if history.count > maxHistoryCount {
            history.removeFirst(history.count - maxHistoryCount)
        }
    }

    public func startMonitoring() {
        guard monitoringTask == nil else { return }
        isMonitoring = true
        monitoringTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.refreshOnce()
                do {
                    try await Task.sleep(for: self.refreshInterval)
                } catch {
                    break
                }
            }
            self.isMonitoring = false
            self.monitoringTask = nil
        }
    }

    public func stopMonitoring() {
        monitoringTask?.cancel()
        monitoringTask = nil
        isMonitoring = false
    }

    public func toggleMonitoring() {
        if isMonitoring {
            stopMonitoring()
        } else {
            startMonitoring()
        }
    }

    public var cpuHistory: [Double] {
        history.map(\.cpu.totalUsagePercent)
    }

    public var memoryHistory: [Double] {
        history.map(\.memory.usagePercent)
    }

    public var diskThroughputHistoryMB: [Double] {
        history.map { $0.disk.totalThroughputBytesPerSecond / 1_048_576.0 }
    }

    public var networkThroughputHistoryMB: [Double] {
        history.map { $0.network.totalThroughputBytesPerSecond / 1_048_576.0 }
    }

    public var gpuHistory: [Double] {
        history.map(\.gpu.utilizationPercent)
    }
}
