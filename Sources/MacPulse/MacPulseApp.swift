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
    @State private var diskScannerViewModel = DiskScannerViewModel(
        scannerProvider: LiveDiskScannerService()
    )
    @State private var junkCleanerViewModel = JunkCleanerViewModel(
        cleanerProvider: LiveJunkCleanerService()
    )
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
                diskScannerViewModel: diskScannerViewModel,
                junkCleanerViewModel: junkCleanerViewModel,
                widgetSettings: widgetSettings
            )
            .preferredColorScheme(widgetSettings.appearanceMode.preferredColorScheme)
            .background(MainWindowOpenerRegistrar(opener: windowOpener))
            .task {
                dashboardViewModel.startMonitoring()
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
            CommandGroup(replacing: .appSettings) {
                Button("Ustawienia…") {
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
