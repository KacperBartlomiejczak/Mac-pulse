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
    @State private var widgetSettings = WidgetSettingsStore()
    @State private var desktopWidgetManager = DesktopWidgetManager()

    init() {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("MacPulse") {
            MainWindowView(
                selectedSection: $selectedSection,
                dashboardViewModel: dashboardViewModel,
                processesViewModel: processesViewModel,
                diskScannerViewModel: diskScannerViewModel,
                widgetSettings: widgetSettings
            )
            .preferredColorScheme(.dark)
            .task {
                dashboardViewModel.startMonitoring()
                desktopWidgetManager.start(
                    settings: widgetSettings,
                    dashboardViewModel: dashboardViewModel
                )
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

        menuBarScene(for: .cpu)
        menuBarScene(for: .memory)
        menuBarScene(for: .disk)
        menuBarScene(for: .network)

        MenuBarExtra(
            isInserted: Binding(
                get: { !widgetSettings.hasAnyMenuBarWidget },
                set: { _ in }
            )
        ) {
            menuBarPopoverContent
        } label: {
            Label("MacPulse", systemImage: "waveform.path.ecg")
        }
        .menuBarExtraStyle(.window)
    }

    private func menuBarScene(for kind: WidgetMetricKind) -> some Scene {
        MenuBarExtra(
            isInserted: Binding(
                get: { widgetSettings.isMenuBarWidgetEnabled(kind) },
                set: { widgetSettings.setMenuBarWidget(kind, enabled: $0) }
            )
        ) {
            menuBarPopoverContent
        } label: {
            MenuBarMetricLabelView(
                kind: kind,
                dashboardViewModel: dashboardViewModel
            )
        }
        .menuBarExtraStyle(.window)
    }

    private var menuBarPopoverContent: some View {
        MenuBarStatusView(
            viewModel: dashboardViewModel,
            widgetSettings: widgetSettings,
            onOpenSettings: openSettings
        )
        .preferredColorScheme(.dark)
        .task {
            dashboardViewModel.startMonitoring()
            desktopWidgetManager.start(
                settings: widgetSettings,
                dashboardViewModel: dashboardViewModel
            )
        }
    }

    private func openSettings() {
        selectedSection = .settings
        NSApp.activate()
        if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
            window.makeKeyAndOrderFront(nil)
        }
    }
}

private struct MenuBarMetricLabelView: View {
    let kind: WidgetMetricKind
    let dashboardViewModel: DashboardViewModel

    var body: some View {
        Label {
            Text(
                MenuBarMetricFormatter.label(
                    for: kind,
                    snapshot: dashboardViewModel.latestSnapshot
                )
            )
            .monospacedDigit()
        } icon: {
            Image(systemName: kind.systemImage)
        }
    }
}
