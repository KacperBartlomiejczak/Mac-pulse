import Foundation
import Observation

@MainActor
@Observable
public final class NotchViewModel {
    public private(set) var snapshot: SystemSnapshot
    public private(set) var displayMode: NotchDisplayMode = .compact
    public private(set) var isPinnedExpanded: Bool = false
    public private(set) var isHovered: Bool = false
    public private(set) var activeAlerts: [NotchAlert] = []
    public private(set) var areAlertsEnabled: Bool = true
    public var isVisible: Bool = true
    public var geometry: NotchGeometry

    public var onDisplayModeChanged: ((NotchDisplayMode) -> Void)?
    public var onLayoutNeedsUpdate: (() -> Void)?
    public var onOpenMainWindow: (() -> Void)?

    private var alertEvaluator: NotchAlertEvaluator
    private var unresponsiveApps: [String] = []
    private let collapseDebounce: Duration
    private var collapseTask: Task<Void, Never>?

    public init(
        snapshot: SystemSnapshot = SystemSnapshot(
            cpu: .zero,
            memory: .zero,
            disk: .zero,
            network: .zero
        ),
        geometry: NotchGeometry = NotchGeometry(hasHardwareNotch: true, safeAreaTop: 34),
        alertThresholds: NotchAlertThresholds = .default,
        collapseDebounce: Duration = .milliseconds(220)
    ) {
        self.snapshot = snapshot
        self.geometry = geometry
        self.alertEvaluator = NotchAlertEvaluator(thresholds: alertThresholds)
        self.collapseDebounce = collapseDebounce
    }

    public var cpuLoadLevel: ResourceLoadLevel {
        snapshot.cpu.loadLevel
    }

    public var memoryLoadLevel: ResourceLoadLevel {
        snapshot.memory.loadLevel
    }

    public var diskLoadLevel: ResourceLoadLevel {
        snapshot.disk.loadLevel
    }

    public var primaryAlert: NotchAlert? {
        activeAlerts.first
    }

    public var hasActiveAlert: Bool {
        !activeAlerts.isEmpty
    }

    public var hasCriticalAlert: Bool {
        cpuLoadLevel == .critical
            || memoryLoadLevel == .critical
            || diskLoadLevel == .critical
            || activeAlerts.contains(where: { $0.severity == .critical })
    }

    public func updateSnapshot(_ newSnapshot: SystemSnapshot, at now: Date = Date()) {
        snapshot = newSnapshot
        reevaluateAlerts(at: now)
    }

    public func updateUnresponsiveApps(_ appNames: [String], at now: Date = Date()) {
        guard unresponsiveApps != appNames else { return }
        unresponsiveApps = appNames
        reevaluateAlerts(at: now)
    }

    public func setAlertsEnabled(_ enabled: Bool, at now: Date = Date()) {
        guard areAlertsEnabled != enabled else { return }
        areAlertsEnabled = enabled
        if !enabled {
            let hadAlert = hasActiveAlert
            activeAlerts = []
            if hadAlert {
                onLayoutNeedsUpdate?()
            }
        } else {
            reevaluateAlerts(at: now)
        }
    }

    public func dismissAlert(_ alert: NotchAlert, at now: Date = Date()) {
        alertEvaluator.dismiss(alert.kind, at: now)
        reevaluateAlerts(at: now)
    }

    public func dismissAllAlerts(at now: Date = Date()) {
        for alert in activeAlerts {
            alertEvaluator.dismiss(alert.kind, at: now)
        }
        reevaluateAlerts(at: now)
    }

    public func setHovered(_ hovering: Bool) {
        isHovered = hovering
        collapseTask?.cancel()
        collapseTask = nil

        if hovering {
            setDisplayMode(.expanded)
        } else if !isPinnedExpanded {
            collapseTask = Task { [weak self] in
                guard let self else { return }
                try? await Task.sleep(for: self.collapseDebounce)
                guard !Task.isCancelled, !self.isHovered, !self.isPinnedExpanded else { return }
                self.setDisplayMode(.compact)
            }
        }
    }

    public func togglePinnedExpanded() {
        collapseTask?.cancel()
        collapseTask = nil
        isPinnedExpanded.toggle()
        setDisplayMode(isPinnedExpanded ? .expanded : (isHovered ? .expanded : .compact))
    }

    public func collapse() {
        collapseTask?.cancel()
        collapseTask = nil
        isPinnedExpanded = false
        isHovered = false
        setDisplayMode(.compact)
    }

    public func openMainWindow() {
        onOpenMainWindow?()
    }

    private func reevaluateAlerts(at now: Date) {
        let previouslyHadAlert = hasActiveAlert
        if areAlertsEnabled {
            activeAlerts = alertEvaluator.evaluate(
                snapshot: snapshot,
                unresponsiveApps: unresponsiveApps,
                now: now
            )
        } else {
            activeAlerts = []
        }

        if previouslyHadAlert != hasActiveAlert {
            onLayoutNeedsUpdate?()
        }
    }

    private func setDisplayMode(_ newMode: NotchDisplayMode) {
        guard displayMode != newMode else { return }
        displayMode = newMode
        onDisplayModeChanged?(newMode)
    }
}
