import Foundation

public protocol SystemMetricsProvider: Sendable {
    func collectSnapshot() async -> SystemSnapshot
}
