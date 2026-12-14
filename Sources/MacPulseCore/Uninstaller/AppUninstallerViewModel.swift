import AppKit
import Foundation
import Observation

@MainActor
@Observable
public final class AppUninstallerViewModel {
    public var searchText = ""
    public var isConfirmingUninstall = false

    public private(set) var apps: [InstalledApp] = []
    public private(set) var selectedApp: InstalledApp?
    public private(set) var scan: AppLeftoverScan?
    public private(set) var selectedLeftoverIDs: Set<String> = []
    public private(set) var isLoadingApps = false
    public private(set) var hasLoaded = false
    public private(set) var isScanningLeftovers = false
    public private(set) var isUninstalling = false
    public private(set) var statusBannerMessage: String?
    public private(set) var needsAppManagementPermission = false

    private let provider: any AppUninstallerProvider
    private var scanToken = 0
    private let openURL: @MainActor (URL) -> Void

    public init(
        provider: any AppUninstallerProvider = LiveAppUninstallerService(),
        openURL: @escaping @MainActor (URL) -> Void = { NSWorkspace.shared.open($0) }
    ) {
        self.provider = provider
        self.openURL = openURL
    }

    // MARK: - Computed

    public var filteredApps: [InstalledApp] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return apps }
        return apps.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || ($0.bundleID?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    public var leftovers: [AppLeftover] { scan?.leftovers ?? [] }

    public var selectedLeftoversBytes: UInt64 {
        leftovers.filter { selectedLeftoverIDs.contains($0.id) }.reduce(0) { $0 + $1.sizeBytes }
    }

    public var totalSelectedBytes: UInt64 {
        (scan?.appSizeBytes ?? 0) + selectedLeftoversBytes
    }

    public var canUninstall: Bool {
        guard let app = selectedApp else { return false }
        return !app.isProtected && !isScanningLeftovers && !isUninstalling && scan != nil
    }

    public func isLeftoverSelected(_ leftover: AppLeftover) -> Bool {
        selectedLeftoverIDs.contains(leftover.id)
    }

    // MARK: - Actions

    public func loadIfNeeded() async {
        guard !hasLoaded, !isLoadingApps else { return }
        await refresh()
    }

    public func refresh() async {
        guard !isLoadingApps else { return }
        isLoadingApps = true
        apps = await provider.listApps()
        hasLoaded = true
        isLoadingApps = false

        if let current = selectedApp {
            if let updated = apps.first(where: { $0.id == current.id }) {
                selectedApp = updated
            } else {
                clearSelection()
            }
        }
    }

    public func select(_ app: InstalledApp) async {
        guard selectedApp?.id != app.id else { return }
        selectedApp = app
        scan = nil
        selectedLeftoverIDs = []
        statusBannerMessage = nil
        isScanningLeftovers = true

        scanToken += 1
        let token = scanToken
        let result = await provider.findLeftovers(for: app)
        // Użytkownik mógł w międzyczasie wybrać inną aplikację.
        guard token == scanToken else { return }

        scan = result
        selectedLeftoverIDs = Set(result.leftovers.map(\.id))
        isScanningLeftovers = false
    }

    public func toggleLeftover(_ leftover: AppLeftover) {
        if selectedLeftoverIDs.contains(leftover.id) {
            selectedLeftoverIDs.remove(leftover.id)
        } else {
            selectedLeftoverIDs.insert(leftover.id)
        }
    }

    public func setAllLeftoversSelected(_ selected: Bool) {
        selectedLeftoverIDs = selected ? Set(leftovers.map(\.id)) : []
    }

    public func requestUninstall() {
        guard let app = selectedApp else { return }
        if app.isProtected {
            statusBannerMessage = AppUninstallerError.protectedApp.localizedDescription
            return
        }
        guard canUninstall else { return }
        isConfirmingUninstall = true
    }

    public func cancelUninstall() {
        isConfirmingUninstall = false
    }

    public func confirmUninstall() async {
        isConfirmingUninstall = false
        guard let app = selectedApp, canUninstall else { return }

        isUninstalling = true
        statusBannerMessage = nil
        needsAppManagementPermission = false
        let chosen = leftovers.filter { selectedLeftoverIDs.contains($0.id) }

        do {
            let result = try await provider.uninstall(app: app, leftovers: chosen)
            apps.removeAll { $0.id == app.id }
            clearSelection()
            let size = ByteFormatter.formatBytes(result.reclaimedBytes)
            var message = L10n.text(
                "Przeniesiono „\(app.name)” do Kosza. Odzyskano \(size).",
                en: "Moved \"\(app.name)\" to Trash. Reclaimed \(size)."
            )
            if result.failedCount > 0 {
                message += " " + L10n.text(
                    "Nie udało się usunąć \(result.failedCount) elementów.",
                    en: "\(result.failedCount) items could not be removed."
                )
            }
            statusBannerMessage = message
        } catch AppUninstallerError.appManagementPermissionRequired {
            statusBannerMessage = AppUninstallerError.appManagementPermissionRequired.localizedDescription
            needsAppManagementPermission = true
            openAppManagementSettings()
        } catch AppUninstallerError.authorizationCancelled {
            statusBannerMessage = nil
        } catch {
            statusBannerMessage = error.localizedDescription
        }

        isUninstalling = false
    }

    public func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    public func openAppManagementSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AppBundles") {
            openURL(url)
        }
    }

    public func clearStatusBanner() {
        statusBannerMessage = nil
        needsAppManagementPermission = false
    }

    private func clearSelection() {
        scanToken += 1
        selectedApp = nil
        scan = nil
        selectedLeftoverIDs = []
        isScanningLeftovers = false
    }
}
