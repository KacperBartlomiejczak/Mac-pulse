import Foundation

public protocol StartupManagerProvider: Sendable {
    func scanItems() async -> StartupScanSummary
    func setEnabled(_ enabled: Bool, item: StartupItem) async throws
    func moveToTrash(item: StartupItem) async throws
}
