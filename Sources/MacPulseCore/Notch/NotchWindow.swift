import AppKit
import SwiftUI

@MainActor
public final class NotchWindow: NSPanel {
    private let viewModel: NotchViewModel
    private var shrinkTask: Task<Void, Never>?
    private var screenObserver: NSObjectProtocol?

    public init(viewModel: NotchViewModel) {
        self.viewModel = viewModel

        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isFloatingPanel = true
        isMovableByWindowBackground = false
        ignoresMouseEvents = false
        level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()))
        collectionBehavior = [.stationary, .canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]

        configureHostingView()
        bindViewModel()
        observeScreenChanges()
    }

    public override var canBecomeKey: Bool { false }
    public override var canBecomeMain: Bool { false }

    public func present() {
        updateGeometryForCurrentScreen()
        updateFrame(for: viewModel.displayMode)
        viewModel.isVisible = true
        alphaValue = 1
        orderFront(nil)
    }

    public func dismiss() {
        shrinkTask?.cancel()
        viewModel.collapse()
        viewModel.isVisible = false

        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if reduceMotion {
            orderOut(nil)
            return
        }

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.2
            animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            Task { @MainActor [weak self] in
                self?.orderOut(nil)
            }
        })
    }

    private func configureHostingView() {
        let hostingView = NSHostingView(rootView: NotchRootView(viewModel: viewModel))
        hostingView.translatesAutoresizingMaskIntoConstraints = false
        contentView = hostingView
    }

    private func bindViewModel() {
        viewModel.onDisplayModeChanged = { [weak self] mode in
            guard let self else { return }
            self.handleDisplayModeChange(mode)
        }
        viewModel.onLayoutNeedsUpdate = { [weak self] in
            guard let self else { return }
            self.handleLayoutNeedsUpdate()
        }
    }

    private func handleDisplayModeChange(_ mode: NotchDisplayMode) {
        shrinkTask?.cancel()
        shrinkTask = nil

        switch mode {
        case .expanded:
            updateFrame(for: .expanded)
        case .compact:
            let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            if reduceMotion {
                updateFrame(for: .compact)
            } else {
                shrinkTask = Task { [weak self] in
                    try? await Task.sleep(for: .milliseconds(320))
                    guard !Task.isCancelled, let self, self.viewModel.displayMode == .compact else { return }
                    self.updateFrame(for: .compact)
                }
            }
        }
    }

    private func handleLayoutNeedsUpdate() {
        shrinkTask?.cancel()
        shrinkTask = nil

        if viewModel.hasActiveAlert {
            updateFrame(for: viewModel.displayMode)
        } else {
            let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            if reduceMotion {
                updateFrame(for: viewModel.displayMode)
            } else {
                let targetMode = viewModel.displayMode
                shrinkTask = Task { [weak self] in
                    try? await Task.sleep(for: .milliseconds(320))
                    guard !Task.isCancelled, let self, self.viewModel.displayMode == targetMode else { return }
                    self.updateFrame(for: targetMode)
                }
            }
        }
    }

    private func observeScreenChanges() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.updateGeometryForCurrentScreen()
                self.updateFrame(for: self.viewModel.displayMode)
            }
        }
    }

    private func targetScreen() -> NSScreen? {
        if let builtInWithNotch = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) {
            return builtInWithNotch
        }
        return NSScreen.main ?? NSScreen.screens.first
    }

    private func updateGeometryForCurrentScreen() {
        guard let screen = targetScreen() else { return }
        let safeTop = screen.safeAreaInsets.top
        let measuredNotchWidth: CGFloat?
        if safeTop > 0,
           let leftArea = screen.auxiliaryTopLeftArea,
           let rightArea = screen.auxiliaryTopRightArea {
            let gap = screen.frame.width - leftArea.width - rightArea.width
            measuredNotchWidth = gap > 0 ? gap : nil
        } else {
            measuredNotchWidth = nil
        }

        let geometry = NotchGeometry(
            hasHardwareNotch: safeTop > 0,
            safeAreaTop: safeTop,
            hardwareNotchWidth: measuredNotchWidth
        )
        viewModel.geometry = geometry
        level = geometry.isFloatingCapsule
            ? .floating
            : NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()))
    }

    private func updateFrame(for mode: NotchDisplayMode) {
        guard let screen = targetScreen() else { return }
        let frame = viewModel.geometry.panelFrame(
            on: screen.frame,
            visibleFrame: screen.visibleFrame,
            for: mode,
            hasActiveAlert: viewModel.hasActiveAlert
        )
        setFrame(frame, display: true)
    }
}
