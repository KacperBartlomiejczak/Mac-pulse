import AppKit
import Observation

@MainActor
public final class NotchOverlayManager {
    public let viewModel = NotchViewModel()

    private var window: NotchWindow?
    private var isObserving = false

    private weak var observedSettings: WidgetSettingsStore?
    private weak var observedDashboard: DashboardViewModel?

    public init() {}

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
        } else {
            if window?.isVisible == true {
                window?.dismiss()
            }
        }
    }
}
