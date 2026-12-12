import AppKit
import Observation
import SwiftUI

@MainActor
public final class DesktopWidgetManager {
    private var panels: [WidgetMetricKind: DesktopWidgetPanel] = [:]
    private var isObserving = false
    private weak var observedSettings: WidgetSettingsStore?
    private weak var observedDashboard: DashboardViewModel?

    public init() {}

    public func start(
        settings: WidgetSettingsStore,
        dashboardViewModel: DashboardViewModel
    ) {
        observedSettings = settings
        observedDashboard = dashboardViewModel

        guard !isObserving else {
            sync(settings: settings, dashboardViewModel: dashboardViewModel)
            return
        }

        isObserving = true
        observeAndSync()
    }

    public func closeAll() {
        for panel in panels.values {
            panel.orderOut(nil)
            panel.close()
        }
        panels.removeAll()
    }

    private func observeAndSync() {
        guard let settings = observedSettings,
              let dashboardViewModel = observedDashboard else {
            isObserving = false
            return
        }

        withObservationTracking {
            sync(settings: settings, dashboardViewModel: dashboardViewModel)
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.observeAndSync()
            }
        }
    }

    private func sync(
        settings: WidgetSettingsStore,
        dashboardViewModel: DashboardViewModel
    ) {
        let enabledKinds = settings.enabledDesktopWidgets
        let placementMode = settings.placementMode
        let widgetStyle = settings.widgetStyle
        let isPositionLocked = settings.isPositionLocked
        _ = settings.layoutResetRevision

        if !enabledKinds.isEmpty {
            dashboardViewModel.startMonitoring()
        }

        // Remove disabled panels
        for kind in Array(panels.keys) where !enabledKinds.contains(kind) {
            if let panel = panels.removeValue(forKey: kind) {
                panel.orderOut(nil)
                panel.close()
            }
        }

        let visibleFrame = (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame
            ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        let size = widgetStyle.panelSize

        for kind in WidgetMetricKind.allCases where enabledKinds.contains(kind) {
            let origin = settings.origin(for: kind, in: visibleFrame)
            let targetFrame = NSRect(origin: origin, size: size)

            if let existingPanel = panels[kind] {
                existingPanel.applyConfiguration(
                    placementMode: placementMode,
                    isPositionLocked: isPositionLocked,
                    targetFrame: targetFrame
                )
                if !existingPanel.isVisible {
                    existingPanel.orderFront(nil)
                }
            } else {
                let rootView = DesktopWidgetCardView(
                    kind: kind,
                    dashboardViewModel: dashboardViewModel,
                    settings: settings
                )
                let panel = DesktopWidgetPanel(
                    metricKind: kind,
                    contentRect: targetFrame,
                    rootView: rootView
                )
                panel.onMoveEnded = { [weak settings] newOrigin in
                    settings?.savePosition(newOrigin, for: kind)
                }
                panel.applyConfiguration(
                    placementMode: placementMode,
                    isPositionLocked: isPositionLocked,
                    targetFrame: targetFrame
                )
                panel.orderFront(nil)
                panels[kind] = panel
            }
        }
    }
}
