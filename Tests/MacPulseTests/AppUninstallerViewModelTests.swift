import Foundation
import Testing
@testable import MacPulseCore

private final class MockUninstallerProvider: AppUninstallerProvider, @unchecked Sendable {
    var apps: [InstalledApp]
    var scan: AppLeftoverScan
    var error: AppUninstallerError?
    private(set) var uninstalledLeftovers: [AppLeftover] = []

    init(apps: [InstalledApp], scan: AppLeftoverScan, error: AppUninstallerError? = nil) {
        self.apps = apps
        self.scan = scan
        self.error = error
    }

    func listApps() async -> [InstalledApp] { apps }
    func findLeftovers(for app: InstalledApp) async -> AppLeftoverScan { scan }

    func uninstall(app: InstalledApp, leftovers: [AppLeftover]) async throws -> AppUninstallResult {
        if let error { throw error }
        uninstalledLeftovers = leftovers
        return AppUninstallResult(
            appTrashed: true,
            trashedLeftoverIDs: Set(leftovers.map(\.id)),
            reclaimedBytes: scan.appSizeBytes + leftovers.reduce(0) { $0 + $1.sizeBytes },
            failedCount: 0
        )
    }
}

@MainActor
@Suite("AppUninstallerViewModel")
struct AppUninstallerViewModelTests {
    private let editor = InstalledApp(name: "Editor", bundleID: "com.acme.Editor", url: URL(fileURLWithPath: "/Applications/Editor.app"))
    private let safari = InstalledApp(name: "Safari", bundleID: "com.apple.Safari", url: URL(fileURLWithPath: "/Applications/Safari.app"), isProtected: true)
    private let prefs = AppLeftover(url: URL(fileURLWithPath: "/tmp/com.acme.Editor.plist"), location: .preferences, sizeBytes: 100)
    private let support = AppLeftover(url: URL(fileURLWithPath: "/tmp/com.acme.Editor"), location: .applicationSupport, sizeBytes: 900)

    private func makeViewModel(
        error: AppUninstallerError? = nil,
        openURL: @escaping @MainActor (URL) -> Void = { _ in }
    ) -> (AppUninstallerViewModel, MockUninstallerProvider) {
        let provider = MockUninstallerProvider(
            apps: [editor, safari],
            scan: AppLeftoverScan(appSizeBytes: 1000, leftovers: [support, prefs]),
            error: error
        )
        return (AppUninstallerViewModel(provider: provider, openURL: openURL), provider)
    }

    @Test("Selecting an app scans leftovers and preselects them all")
    func selectScans() async {
        let (vm, _) = makeViewModel()
        await vm.loadIfNeeded()
        await vm.select(editor)

        #expect(vm.selectedLeftoverIDs.count == 2)
        #expect(vm.totalSelectedBytes == 2000)
        #expect(vm.canUninstall)
    }

    @Test("Toggling a leftover updates the reclaim total")
    func toggleLeftover() async {
        let (vm, _) = makeViewModel()
        await vm.select(editor)
        vm.toggleLeftover(support)

        #expect(vm.selectedLeftoversBytes == 100)
        vm.setAllLeftoversSelected(false)
        #expect(vm.totalSelectedBytes == 1000)
    }

    @Test("Search filters by name and bundle ID")
    func search() async {
        let (vm, _) = makeViewModel()
        await vm.refresh()
        vm.searchText = "apple"
        #expect(vm.filteredApps.map(\.name) == ["Safari"])
    }

    @Test("Protected apps cannot be uninstalled")
    func protectedApp() async {
        let (vm, _) = makeViewModel()
        await vm.select(safari)
        #expect(!vm.canUninstall)
        vm.requestUninstall()
        #expect(!vm.isConfirmingUninstall)
        #expect(vm.statusBannerMessage != nil)
    }

    @Test("Confirming uninstall passes only selected leftovers and removes the app")
    func confirmUninstall() async {
        let (vm, provider) = makeViewModel()
        await vm.refresh()
        await vm.select(editor)
        vm.toggleLeftover(prefs)
        vm.requestUninstall()
        #expect(vm.isConfirmingUninstall)

        await vm.confirmUninstall()

        #expect(provider.uninstalledLeftovers.map(\.id) == [support.id])
        #expect(!vm.apps.contains(editor))
        #expect(vm.selectedApp == nil)
        #expect(vm.statusBannerMessage != nil)
    }

    @Test("Uninstall failure keeps the app and shows the error")
    func uninstallFailure() async {
        let (vm, _) = makeViewModel(error: .appIsRunning)
        await vm.refresh()
        await vm.select(editor)
        vm.requestUninstall()
        await vm.confirmUninstall()

        #expect(vm.apps.contains(editor))
        #expect(vm.statusBannerMessage == AppUninstallerError.appIsRunning.localizedDescription)
    }

    @Test("Cancelling the administrator password prompt keeps the app and shows no error")
    func authorizationCancelled() async {
        var opened: [URL] = []
        let (vm, _) = makeViewModel(error: .authorizationCancelled, openURL: { opened.append($0) })
        await vm.refresh()
        await vm.select(editor)
        vm.requestUninstall()
        await vm.confirmUninstall()

        #expect(vm.apps.contains(editor))
        #expect(vm.statusBannerMessage == nil)
        #expect(!vm.needsAppManagementPermission)
        #expect(opened.isEmpty)
    }

    @Test("Missing App Management permission opens System Settings and shows a localized message")
    func appManagementPermission() async {
        var opened: [URL] = []
        let (vm, _) = makeViewModel(error: .appManagementPermissionRequired, openURL: { opened.append($0) })
        await vm.refresh()
        await vm.select(editor)
        vm.requestUninstall()
        await vm.confirmUninstall()

        #expect(vm.needsAppManagementPermission)
        #expect(opened.map(\.absoluteString) == ["x-apple.systempreferences:com.apple.preference.security?Privacy_AppBundles"])
        #expect(vm.statusBannerMessage == AppUninstallerError.appManagementPermissionRequired.localizedDescription)
        #expect(vm.apps.contains(editor))

        vm.clearStatusBanner()
        #expect(!vm.needsAppManagementPermission)
    }

    @Test(
        "Permission errors are recognized, including nested ones",
        arguments: [
            (NSError(domain: NSCocoaErrorDomain, code: NSFileWriteNoPermissionError), true),
            (NSError(domain: NSPOSIXErrorDomain, code: Int(EPERM)), true),
            (NSError(domain: NSCocoaErrorDomain, code: 1, userInfo: [NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: Int(EACCES))]), true),
            (NSError(domain: NSCocoaErrorDomain, code: NSFileNoSuchFileError), false)
        ]
    )
    func permissionDetection(error: NSError, expected: Bool) {
        #expect(AppUninstallerError.isPermissionDenied(error) == expected)
    }
}
