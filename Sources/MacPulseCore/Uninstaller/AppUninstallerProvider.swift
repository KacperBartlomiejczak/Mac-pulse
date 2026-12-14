import Foundation

public protocol AppUninstallerProvider: Sendable {
    func listApps() async -> [InstalledApp]
    func findLeftovers(for app: InstalledApp) async -> AppLeftoverScan
    func uninstall(app: InstalledApp, leftovers: [AppLeftover]) async throws -> AppUninstallResult
}
