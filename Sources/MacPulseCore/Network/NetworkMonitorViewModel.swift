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

    public var searchQuery: String = ""
    public var selectedFilter: NetworkConnectionFilter = .all

    private let provider: any NetworkMonitorProviding
    private let refreshInterval: Duration
    private var monitoringTask: Task<Void, Never>?
    private var cachedPublicIP: String?

    public init(
        provider: any NetworkMonitorProviding = LiveNetworkMonitorService(),
        refreshInterval: Duration = .seconds(3)
    ) {
        self.provider = provider
        self.refreshInterval = refreshInterval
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
