import Foundation

public protocol NetworkMonitorProviding: Sendable {
    func collectConnections() async -> [NetworkConnectionEntry]
    func collectWiFiStatus() async -> WiFiStatusInfo
    func fetchPublicIP() async -> String?
}
