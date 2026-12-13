import AppKit
import Foundation
import Observation

@MainActor
@Observable
public final class NetworkMonitorViewModel {
    public private(set) var connections: [NetworkConnectionEntry] = []
    public private(set) var wifiStatus: WiFiStatusInfo = .disconnected
    public private(set) var isMonitoring = false
    public private(set) var isLoading = false
    public private(set) var isFetchingPublicIP = false
    public private(set) var lastUpdated: Date?
    public private(set) var usageSummary: NetworkUsageSummary = .empty(for: .today)
    public private(set) var isTrackingUsage = false
    public private(set) var lastUsageSampledAt: Date?

    public var selectedTab: NetworkViewTab = .liveConnections
    public var selectedUsagePeriod: NetworkUsagePeriod = .today {
        didSet {
            refreshUsageSummary()
        }
    }
    public var usageSearchQuery: String = ""
    public var searchQuery: String = ""
    public var selectedFilter: NetworkConnectionFilter = .all

    private let provider: any NetworkMonitorProviding
    private let usageStore: NetworkUsageStore
    private let refreshInterval: Duration
    private let usageRefreshInterval: Duration
    private var monitoringTask: Task<Void, Never>?
    private var usageTrackingTask: Task<Void, Never>?
    private var usageAggregator: NetworkUsageAggregator
    private var cachedPublicIP: String?

    public init(
        provider: any NetworkMonitorProviding = LiveNetworkMonitorService(),
        usageStore: NetworkUsageStore = NetworkUsageStore(),
        refreshInterval: Duration = .seconds(3),
        usageRefreshInterval: Duration = .seconds(15)
    ) {
        self.provider = provider
        self.usageStore = usageStore
        self.refreshInterval = refreshInterval
        self.usageRefreshInterval = usageRefreshInterval
        let loaded = usageStore.loadBuckets()
        self.usageAggregator = NetworkUsageAggregator(buckets: loaded)
        self.usageSummary = self.usageAggregator.summary(for: .today)
    }

    public var filteredConnections: [NetworkConnectionEntry] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return connections.filter { entry in
            switch selectedFilter {
            case .all:
                break
            case .established:
                guard entry.state == .established else { return false }
            case .listening:
                guard entry.state == .listen else { return false }
            }

            guard !query.isEmpty else { return true }
            if entry.processName.lowercased().contains(query) { return true }
            if String(entry.pid).contains(query) { return true }
            if entry.remoteHost.lowercased().contains(query) { return true }
            if entry.localAddress.lowercased().contains(query) { return true }
            if let remotePort = entry.remotePort, String(remotePort).contains(query) { return true }
            if let localPort = entry.localPort, String(localPort).contains(query) { return true }
            return false
        }
    }

    public var establishedCount: Int {
        connections.count(where: { $0.state == .established })
    }

    public var listeningCount: Int {
        connections.count(where: { $0.state == .listen })
    }

    public var uniqueProcessCount: Int {
        Set(connections.map(\.pid)).count
    }

    public var filteredUsageApps: [AppNetworkUsageRecord] {
        let query = usageSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return usageSummary.apps }
        return usageSummary.apps.filter { record in
            if record.appName.lowercased().contains(query) { return true }
            if let path = record.appPath?.lowercased(), path.contains(query) { return true }
            return false
        }
    }

    public func startUsageTracking() {
        guard usageTrackingTask == nil else { return }
        isTrackingUsage = true
        usageTrackingTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.sampleNetworkUsageOnce()
                do {
                    try await Task.sleep(for: self.usageRefreshInterval)
                } catch {
                    break
                }
            }
            self.isTrackingUsage = false
            self.usageTrackingTask = nil
        }
    }

    public func stopUsageTracking() {
        usageTrackingTask?.cancel()
        usageTrackingTask = nil
        isTrackingUsage = false
    }

    public func sampleNetworkUsageOnce(at date: Date = Date()) async {
        let samples = await provider.collectProcessNetworkSamples()
        let recorded = usageAggregator.ingest(samples: samples, at: date)
        lastUsageSampledAt = date
        if recorded {
            usageStore.saveBuckets(usageAggregator.buckets)
        }
        refreshUsageSummary(at: date)
    }

    public func resetUsageHistory() {
        usageAggregator.resetAll()
        usageStore.clear()
        refreshUsageSummary()
    }

    public func refreshUsageSummary(at date: Date = Date()) {
        usageSummary = usageAggregator.summary(for: selectedUsagePeriod, at: date)
    }

    public func startMonitoring() {
        guard monitoringTask == nil else { return }
        isMonitoring = true
        monitoringTask = Task { [weak self] in
            guard let self else { return }
            if self.cachedPublicIP == nil {
                Task { @MainActor [weak self] in
                    await self?.refreshPublicIP()
                }
            }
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

    public func refreshOnce() async {
        isLoading = true
        async let connectionsTask = provider.collectConnections()
        async let wifiTask = provider.collectWiFiStatus()

        let nextConnections = await connectionsTask
        let nextWiFi = await wifiTask

        connections = nextConnections
        wifiStatus = nextWiFi.withPublicIP(cachedPublicIP)
        lastUpdated = Date()
        isLoading = false
    }

    public func refreshPublicIP() async {
        guard !isFetchingPublicIP else { return }
        isFetchingPublicIP = true
        let ip = await provider.fetchPublicIP()
        cachedPublicIP = ip
        wifiStatus = wifiStatus.withPublicIP(ip)
        isFetchingPublicIP = false
    }

    public func copyToClipboard(_ value: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(value, forType: .string)
    }
}
