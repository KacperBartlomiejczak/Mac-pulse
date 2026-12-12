import AppKit
import SwiftUI

@MainActor
final class DesktopWidgetPanel: NSPanel, NSWindowDelegate {
    let metricKind: WidgetMetricKind
    var onMoveEnded: ((CGPoint) -> Void)?

    private var isUpdatingFrameProgrammatically = false

    init<Content: View>(
        metricKind: WidgetMetricKind,
        contentRect: NSRect,
        rootView: Content
    ) {
        self.metricKind = metricKind
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        hidesOnDeactivate = false
        isFloatingPanel = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        delegate = self

        let hostingView = NSHostingView(rootView: rootView)
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        contentView = hostingView
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func applyConfiguration(
        placementMode: DesktopWidgetPlacementMode,
        isPositionLocked: Bool,
        targetFrame: NSRect
    ) {
        level = placementMode.windowLevel
        isFloatingPanel = (placementMode == .floating)
        isMovableByWindowBackground = !isPositionLocked

        switch placementMode {
        case .desktop:
            collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        case .floating:
            collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        }

        if frame != targetFrame {
            isUpdatingFrameProgrammatically = true
            setFrame(targetFrame, display: true)
            isUpdatingFrameProgrammatically = false
        }
    }

    func windowDidMove(_ notification: Notification) {
        guard !isUpdatingFrameProgrammatically else { return }
        onMoveEnded?(frame.origin)
    }
}
