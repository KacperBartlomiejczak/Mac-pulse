import Foundation
import Observation

@MainActor
@Observable
public final class NotchViewModel {
    public private(set) var snapshot: SystemSnapshot
    public private(set) var displayMode: NotchDisplayMode = .compact
    public private(set) var isPinnedExpanded: Bool = false
    public private(set) var isHovered: Bool = false
    public var isVisible: Bool = true
    public var geometry: NotchGeometry

    public var onDisplayModeChanged: ((NotchDisplayMode) -> Void)?
    public var onOpenMainWindow: (() -> Void)?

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
        collapseDebounce: Duration = .milliseconds(220)
    ) {
        self.snapshot = snapshot
        self.geometry = geometry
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

    public var hasCriticalAlert: Bool {
        cpuLoadLevel == .critical || memoryLoadLevel == .critical || diskLoadLevel == .critical
    }

    public func updateSnapshot(_ newSnapshot: SystemSnapshot) {
        snapshot = newSnapshot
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

    private func setDisplayMode(_ newMode: NotchDisplayMode) {
        guard displayMode != newMode else { return }
        displayMode = newMode
        onDisplayModeChanged?(newMode)
    }
}
