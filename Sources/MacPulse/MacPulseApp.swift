import AppKit
import MacPulseCore
import SwiftUI

@main
struct MacPulseApp: App {
    @State private var selectedSection: NavigationSection = .dashboard
    @State private var dashboardViewModel = DashboardViewModel(
        metricsProvider: LiveSystemMetricsService()
    )
    @State private var processesViewModel = ProcessesViewModel(
        processProvider: LiveProcessMonitorService()
    )
    @State private var timelineViewModel = TimelineViewModel()
    @State private var networkMonitorViewModel = NetworkMonitorViewModel()
    @State private var diskScannerViewModel = DiskScannerViewModel(
        scannerProvider: LiveDiskScannerService()
    )
    @State private var junkCleanerViewModel = JunkCleanerViewModel(
        cleanerProvider: LiveJunkCleanerService()
    )
    @State private var duplicateFinderViewModel = DuplicateFinderViewModel()
    @State private var startupViewModel = StartupManagerViewModel()
    @State private var uninstallerViewModel = AppUninstallerViewModel()
    @State private var updateViewModel = AppUpdateViewModel()
    @State private var widgetSettings = WidgetSettingsStore()
    @State private var menuBarManager = MenuBarStatusManager()
    @State private var notchManager = NotchOverlayManager()

    private let sharedWidgetStore = SharedWidgetSnapshotStore()
    private let windowOpener = MainWindowOpener()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("MacPulse", id: MainWindowOpener.windowID) {
            MainWindowView(
                selectedSection: $selectedSection,
                dashboardViewModel: dashboardViewModel,
                processesViewModel: processesViewModel,
                timelineViewModel: timelineViewModel,
                networkMonitorViewModel: networkMonitorViewModel,
                diskScannerViewModel: diskScannerViewModel,
                duplicateFinderViewModel: duplicateFinderViewModel,
                junkCleanerViewModel: junkCleanerViewModel,
                startupViewModel: startupViewModel,
                uninstallerViewModel: uninstallerViewModel,
                updateViewModel: updateViewModel,
                widgetSettings: widgetSettings
            )
            .preferredColorScheme(widgetSettings.appearanceMode.preferredColorScheme)
            .background(MainWindowOpenerRegistrar(opener: windowOpener))
            .task {
                dashboardViewModel.startMonitoring()
                timelineViewModel.startRecording()
                networkMonitorViewModel.startUsageTracking()
                menuBarManager.start(
                    settings: widgetSettings,
                    dashboardViewModel: dashboardViewModel,
                    onOpenMainWindow: { openMainWindow() },
                    onOpenSettings: { openSettings() }
                )
                notchManager.start(
                    settings: widgetSettings,
                    dashboardViewModel: dashboardViewModel,
                    onOpenMainWindow: { openMainWindow() }
                )
            }
            .task {
                await syncSnapshotsToWidgetExtension()
            }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1080, height: 720)
        .commands {
            CommandGroup(after: .appInfo) {
                Button(L10n.text("Sprawdź aktualizacje…", en: "Check for Updates…")) {
                    selectedSection = .settings
                    openMainWindow()
                    Task { await updateViewModel.checkForUpdates() }
                }
            }
            CommandGroup(replacing: .appSettings) {
                Button(L10n.text("Ustawienia…", en: "Settings…")) {
                    openSettings()
                }
                .keyboardShortcut(",", modifiers: [.command])
            }
        }
    }

    private func openMainWindow() {
        NSApp.activate()
        if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
            window.deminiaturize(nil)
            window.makeKeyAndOrderFront(nil)
        } else {
            windowOpener.open()
        }
    }

    private func openSettings() {
        selectedSection = .settings
        openMainWindow()
    }

    private func syncSnapshotsToWidgetExtension() async {
        while !Task.isCancelled {
            if let snapshot = dashboardViewModel.latestSnapshot {
                sharedWidgetStore.save(snapshot)
                sharedWidgetStore.reloadWidgets()
            }
            try? await Task.sleep(for: .seconds(30))
        }
    }
}
