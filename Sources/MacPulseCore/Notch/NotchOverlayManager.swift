import AppKit
import Observation

@MainActor
public final class NotchOverlayManager {
    public let viewModel = NotchViewModel()

    private let unresponsiveAppMonitor: any UnresponsiveAppProviding
    private var window: NotchWindow?
    private var isObserving = false
    private var unresponsiveMonitorTask: Task<Void, Never>?

    private weak var observedSettings: WidgetSettingsStore?
    private weak var observedDashboard: DashboardViewModel?

    public init(unresponsiveAppMonitor: any UnresponsiveAppProviding = LiveUnresponsiveAppMonitor()) {
        self.unresponsiveAppMonitor = unresponsiveAppMonitor
    }

    public func start(
        settings: WidgetSettingsStore,
        dashboardViewModel: DashboardViewModel,
        onOpenMainWindow: @escaping () -> Void
    ) {
        observedSettings = settings
        observedDashboard = dashboardViewModel
        viewModel.onOpenMainWindow = onOpenMainWindow

        guard !isObserving else {
            sync(settings: settings, dashboardViewModel: dashboardViewModel)
            return
        }

        isObserving = true
        observeAndSync()
    }

    public func stop() {
        isObserving = false
        stopUnresponsiveMonitor()
        window?.dismiss()
        window = nil
    }

    private func observeAndSync() {
        guard isObserving,
              let settings = observedSettings,
              let dashboardViewModel = observedDashboard else {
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
        viewModel.setAlertsEnabled(settings.areNotchAlertsEnabled)

        if let snapshot = dashboardViewModel.latestSnapshot {
            viewModel.updateSnapshot(snapshot)
        }

        if settings.isNotchEnabled {
            if window == nil {
                window = NotchWindow(viewModel: viewModel)
            }
            if window?.isVisible != true {
                window?.present()
            }
            if settings.areNotchAlertsEnabled {
                startUnresponsiveMonitorIfNeeded()
            } else {
                stopUnresponsiveMonitor()
            }
        } else {
            stopUnresponsiveMonitor()
            if window?.isVisible == true {
                window?.dismiss()
            }
        }
    }

    private func startUnresponsiveMonitorIfNeeded() {
        guard unresponsiveMonitorTask == nil else { return }
        let monitor = unresponsiveAppMonitor
        unresponsiveMonitorTask = Task { [weak self] in
            while !Task.isCancelled {
                let unresponsive = await monitor.detectUnresponsiveApps()
                guard !Task.isCancelled else { break }
                self?.viewModel.updateUnresponsiveApps(unresponsive)
                try? await Task.sleep(for: .seconds(5))
            }
        }
    }

    private func stopUnresponsiveMonitor() {
        unresponsiveMonitorTask?.cancel()
        unresponsiveMonitorTask = nil
        viewModel.updateUnresponsiveApps([])
    }
}
