import Foundation
import MacPulseCore
import Testing

private struct MockNetworkMonitorProvider: NetworkMonitorProviding {
    let connections: [NetworkConnectionEntry]
    let wifi: WiFiStatusInfo
    let publicIP: String?

    func collectConnections() async -> [NetworkConnectionEntry] {
        connections
    }

    func collectWiFiStatus() async -> WiFiStatusInfo {
        wifi
    }

    func fetchPublicIP() async -> String? {
        publicIP
    }
}

@Suite("NetworkMonitorViewModel & WiFiStatusInfo")
@MainActor
struct NetworkMonitorViewModelTests {
    @Test("Maps Wi-Fi RSSI signal strength to semantic load levels")
    func mapsWiFiSignalStrength() {
        let strong = WiFiStatusInfo(isConnected: true, rssiDbm: -52)
        let medium = WiFiStatusInfo(isConnected: true, rssiDbm: -68)
        let weak = WiFiStatusInfo(isConnected: true, rssiDbm: -82)

        #expect(strong.signalLoadLevel == .optimal)
        #expect(medium.signalLoadLevel == .elevated)
        #expect(weak.signalLoadLevel == .critical)
    }

    @Test("Filters connections by state and searches by process, host, and port")
    func filtersAndSearchesConnections() async {
        let entries = [
            NetworkConnectionEntry(
                pid: 10,
                processName: "Safari",
                protocolKind: .tcp,
                localAddress: "192.168.1.10",
                localPort: 51000,
                remoteHost: "140.82.121.4",
                remotePort: 443,
                state: .established
            ),
            NetworkConnectionEntry(
                pid: 20,
                processName: "postgres",
                protocolKind: .tcp,
                localAddress: "127.0.0.1",
                localPort: 5432,
                remoteHost: "",
                remotePort: nil,
                state: .listen
            )
        ]

        let wifi = WiFiStatusInfo(
            isConnected: true,
            interfaceName: "en0",
            ssid: "Office-5G",
            rssiDbm: -54,
            transmitRateMbps: 866,
            channelNumber: 36,
            localIPv4: "192.168.1.10"
        )

        let vm = NetworkMonitorViewModel(
            provider: MockNetworkMonitorProvider(connections: entries, wifi: wifi, publicIP: "203.0.113.42")
        )

        await vm.refreshOnce()
        await vm.refreshPublicIP()

        #expect(vm.connections.count == 2)
        #expect(vm.establishedCount == 1)
        #expect(vm.listeningCount == 1)
        #expect(vm.uniqueProcessCount == 2)
        #expect(vm.wifiStatus.publicIPv4 == "203.0.113.42")

        vm.selectedFilter = .established
        #expect(vm.filteredConnections.map(\.processName) == ["Safari"])

        vm.selectedFilter = .listening
        #expect(vm.filteredConnections.map(\.processName) == ["postgres"])

        vm.selectedFilter = .all
        vm.searchQuery = "5432"
        #expect(vm.filteredConnections.map(\.processName) == ["postgres"])

        vm.searchQuery = "140.82"
        #expect(vm.filteredConnections.map(\.processName) == ["Safari"])
    }
}
