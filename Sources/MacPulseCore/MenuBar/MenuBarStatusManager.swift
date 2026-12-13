import AppKit
import Observation
import SwiftUI

@MainActor
public final class MenuBarStatusManager: NSObject {
    private struct RenderedSegmentState: Equatable {
        let kind: WidgetMetricKind
        let text: String
        let sparklineSignature: [Int]
    }

    private struct RenderedStripState: Equatable {
        let segments: [RenderedSegmentState]
        let format: MenuBarValueFormat
        let position: MenuBarTextPosition
        let displayStyle: MenuBarDisplayStyle
    }

    private var statusItem: NSStatusItem?
    private var renderedState: RenderedStripState?
    private var cachedIcons: [WidgetMetricKind: NSImage] = [:]
    private var fallbackItem: NSStatusItem?
    private var popover: NSPopover?
    private var isObserving = false

    private weak var observedSettings: WidgetSettingsStore?
    private weak var observedDashboard: DashboardViewModel?
    private var onOpenMainWindow: (() -> Void)?
    private var onOpenSettings: (() -> Void)?

    public static let titleFont = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
    public static let segmentSpacing: CGFloat = 8
    public static let iconTextSpacing: CGFloat = 3
    public static let stripHorizontalInset: CGFloat = 4

    private static let iconConfig = NSImage.SymbolConfiguration(pointSize: 12.5, weight: .medium)
    private static let iconSlotWidth: CGFloat = 15
    private static let sparklineSlotWidth: CGFloat = MenuBarSparklineRenderer.defaultSize.width + 2
    private static let horizontalPadding: CGFloat = 6
    private static let stripHeight: CGFloat = 22

    public override init() {
        super.init()
    }

    public static func fixedLength(
        for kind: WidgetMetricKind,
        format: MenuBarValueFormat,
        displayStyle: MenuBarDisplayStyle = .compactText
    ) -> CGFloat {
        let template = "\(MenuBarMetricFormatter.sizingTemplate(for: kind, format: format)) "
        let textWidth = ceil((template as NSString).size(withAttributes: [.font: titleFont]).width)
        let visualWidth = displayStyle == .sparkline ? sparklineSlotWidth : iconSlotWidth
        return textWidth + visualWidth + horizontalPadding
    }

    public func start(
        settings: WidgetSettingsStore,
        dashboardViewModel: DashboardViewModel,
        onOpenMainWindow: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void
    ) {
        observedSettings = settings
        observedDashboard = dashboardViewModel
        self.onOpenMainWindow = onOpenMainWindow
        self.onOpenSettings = onOpenSettings

        guard !isObserving else {
            sync(settings: settings, dashboardViewModel: dashboardViewModel)
            return
        }

        isObserving = true
        observeAndSync()
    }

    public func stop() {
        isObserving = false
        closePopover()
        popover = nil
        if let statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
            self.statusItem = nil
        }
        renderedState = nil
        if let fallbackItem {
            NSStatusBar.system.removeStatusItem(fallbackItem)
            self.fallbackItem = nil
        }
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
        let enabled = settings.enabledMenuBarWidgets
        let format = settings.menuBarValueFormat
        let textPosition = settings.menuBarTextPosition
        let displayStyle = settings.menuBarDisplayStyle
        let snapshot = dashboardViewModel.latestSnapshot

        let activeKinds = WidgetMetricKind.allCases.filter { enabled.contains($0) }

        if activeKinds.isEmpty {
            if let statusItem {
                NSStatusBar.system.removeStatusItem(statusItem)
                self.statusItem = nil
            }
            renderedState = nil
            ensureFallbackItem()
            return
        }

        if let fallbackItem {
            NSStatusBar.system.removeStatusItem(fallbackItem)
            self.fallbackItem = nil
        }

        let item = statusItem ?? makeCombinedStatusItem()
        statusItem = item

        var segments: [RenderedSegmentState] = []
        segments.reserveCapacity(activeKinds.count)
        var historyByKind: [WidgetMetricKind: [Double]] = [:]

        for kind in activeKinds {
            let valueText = MenuBarMetricFormatter.label(
                for: kind,
                snapshot: snapshot,
                format: format
            )
            let history = historyValues(for: kind, from: dashboardViewModel)
            historyByKind[kind] = history
            let signature = displayStyle == .sparkline
                ? MenuBarSparklineRenderer.quantizedSignature(from: history, fixedMax: fixedSparklineMax(for: kind))
                : []
            segments.append(
                RenderedSegmentState(
                    kind: kind,
                    text: valueText,
                    sparklineSignature: signature
                )
            )
        }

        let nextState = RenderedStripState(
            segments: segments,
            format: format,
            position: textPosition,
            displayStyle: displayStyle
        )

        guard renderedState != nextState else { return }
        renderedState = nextState

        updateCombinedStatusItem(
            item,
            state: nextState,
            historyByKind: historyByKind
        )
    }

    private func makeCombinedStatusItem() -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.autosaveName = "MacPulse.MenuBar.strip"
        configureButtonTarget(item.button)
        if let button = item.button {
            button.imagePosition = .imageOnly
            button.title = ""
        }
        return item
    }

    private func updateCombinedStatusItem(
        _ item: NSStatusItem,
        state: RenderedStripState,
        historyByKind: [WidgetMetricKind: [Double]]
    ) {
        guard let button = item.button else { return }

        let image = renderStripImage(state: state, historyByKind: historyByKind)
        button.image = image
        button.title = ""
        item.length = ceil(image.size.width) + 4

        let summary = state.segments
            .map { "\($0.kind.title): \($0.text)" }
            .joined(separator: "  •  ")
        button.toolTip = L10n.text(
            "\(summary) — lewy klik: podgląd, prawy klik: menu",
            en: "\(summary) — left-click: overview, right-click: menu"
        )
    }

    private func renderStripImage(
        state: RenderedStripState,
        historyByKind: [WidgetMetricKind: [Double]]
    ) -> NSImage {
        let textAttributes: [NSAttributedString.Key: Any] = [
            .font: Self.titleFont,
            .foregroundColor: NSColor.black
        ]

        struct LayoutSegment {
            let text: NSString
            let textSize: CGSize
            let visual: NSImage?
            let visualSize: CGSize
            let totalWidth: CGFloat
        }

        var layouts: [LayoutSegment] = []
        layouts.reserveCapacity(state.segments.count)

        for segment in state.segments {
            let nsText = segment.text as NSString
            let measuredTextSize = nsText.size(withAttributes: textAttributes)
            let minTextWidth = minimumCompactTextWidth(for: segment.kind, format: state.format)
            let textWidth = max(ceil(measuredTextSize.width), minTextWidth)

            let visual: NSImage?
            let visualSize: CGSize
            switch state.displayStyle {
            case .compactText:
                let iconImage = icon(for: segment.kind)
                visual = iconImage
                let rawSize = iconImage?.size ?? CGSize(width: 14, height: 14)
                visualSize = CGSize(width: ceil(rawSize.width), height: ceil(rawSize.height))
            case .sparkline:
                let values = historyByKind[segment.kind] ?? []
                let spark = MenuBarSparklineRenderer.renderTemplateImage(
                    values: values,
                    fixedMax: fixedSparklineMax(for: segment.kind)
                )
                visual = spark
                visualSize = spark.size
            }

            let segmentWidth = textWidth + Self.iconTextSpacing + visualSize.width
            layouts.append(
                LayoutSegment(
                    text: nsText,
                    textSize: CGSize(width: textWidth, height: ceil(measuredTextSize.height)),
                    visual: visual,
                    visualSize: visualSize,
                    totalWidth: segmentWidth
                )
            )
        }

        let segmentsTotalWidth = layouts.reduce(CGFloat(0)) { $0 + $1.totalWidth }
        let interSegmentGaps = CGFloat(max(layouts.count - 1, 0)) * Self.segmentSpacing
        let totalWidth = max(Self.stripHorizontalInset * 2 + segmentsTotalWidth + interSegmentGaps, 22)
        let canvasSize = CGSize(width: ceil(totalWidth), height: Self.stripHeight)

        let image = NSImage(size: canvasSize, flipped: false) { _ in
            var cursorX = Self.stripHorizontalInset

            for (index, segment) in layouts.enumerated() {
                let textY = floor((canvasSize.height - segment.textSize.height) / 2.0) + 0.5
                let visualY = floor((canvasSize.height - segment.visualSize.height) / 2.0)

                if state.position == .leading {
                    let measuredWidth = ceil(segment.text.size(withAttributes: textAttributes).width)
                    let textX = cursorX + (segment.textSize.width - measuredWidth)
                    segment.text.draw(at: NSPoint(x: textX, y: textY), withAttributes: textAttributes)

                    let visualX = cursorX + segment.textSize.width + Self.iconTextSpacing
                    if let visual = segment.visual {
                        visual.draw(
                            in: NSRect(origin: NSPoint(x: visualX, y: visualY), size: segment.visualSize),
                            from: .zero,
                            operation: .sourceOver,
                            fraction: 1.0
                        )
                    }
                } else {
                    if let visual = segment.visual {
                        visual.draw(
                            in: NSRect(origin: NSPoint(x: cursorX, y: visualY), size: segment.visualSize),
                            from: .zero,
                            operation: .sourceOver,
                            fraction: 1.0
                        )
                    }

                    let textX = cursorX + segment.visualSize.width + Self.iconTextSpacing
                    segment.text.draw(at: NSPoint(x: textX, y: textY), withAttributes: textAttributes)
                }

                cursorX += segment.totalWidth
                if index < layouts.count - 1 {
                    cursorX += Self.segmentSpacing
                }
            }

            return true
        }

        image.isTemplate = true
        return image
    }

    private func minimumCompactTextWidth(
        for kind: WidgetMetricKind,
        format: MenuBarValueFormat
    ) -> CGFloat {
        let sample: String
        switch kind {
        case .cpu:
            sample = "99%"
        case .memory:
            sample = format == .capacity ? "9.9 GB" : "99%"
        case .disk:
            sample = format == .capacity ? "99 GB" : "99%"
        case .network:
            sample = "↓ 0 B/s"
        }
        return ceil((sample as NSString).size(withAttributes: [.font: Self.titleFont]).width)
    }

    private func historyValues(
        for kind: WidgetMetricKind,
        from dashboardViewModel: DashboardViewModel
    ) -> [Double] {
        switch kind {
        case .cpu:
            dashboardViewModel.cpuHistory
        case .memory:
            dashboardViewModel.memoryHistory
        case .disk:
            dashboardViewModel.diskThroughputHistoryMB
        case .network:
            dashboardViewModel.networkThroughputHistoryMB
        }
    }

    private func fixedSparklineMax(for kind: WidgetMetricKind) -> Double? {
        switch kind {
        case .cpu, .memory:
            100.0
        case .disk, .network:
            nil
        }
    }

    private func ensureFallbackItem() {
        guard fallbackItem == nil else { return }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.autosaveName = "MacPulse.MenuBar.main"
        if let button = item.button {
            let icon = NSImage(
                systemSymbolName: "waveform.path.ecg",
                accessibilityDescription: "MacPulse"
            )?.withSymbolConfiguration(Self.iconConfig)
            icon?.isTemplate = true
            button.image = icon
            button.title = ""
            button.toolTip = L10n.text(
                "MacPulse — kliknij, aby otworzyć szybki podgląd",
                en: "MacPulse — click to open quick overview"
            )
            configureButtonTarget(button)
        }
        fallbackItem = item
    }

    private func configureButtonTarget(_ button: NSStatusBarButton?) {
        guard let button else { return }
        button.target = self
        button.action = #selector(handleStatusItemClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    private func icon(for kind: WidgetMetricKind) -> NSImage? {
        if let cached = cachedIcons[kind] {
            return cached
        }
        let image = NSImage(
            systemSymbolName: kind.systemImage,
            accessibilityDescription: kind.title
        )?.withSymbolConfiguration(Self.iconConfig)
        image?.isTemplate = true
        if let image {
            cachedIcons[kind] = image
        }
        return image
    }

    @objc
    private func handleStatusItemClick(_ sender: NSStatusBarButton) {
        let eventType = NSApp.currentEvent?.type
        if eventType == .rightMouseUp {
            closePopover()
            showContextMenu(from: sender)
        } else {
            togglePopover(from: sender)
        }
    }

    private func togglePopover(from button: NSStatusBarButton) {
        if let popover, popover.isShown {
            popover.performClose(nil)
            return
        }

        guard let dashboardViewModel = observedDashboard else {
            onOpenMainWindow?()
            return
        }

        let popover = ensurePopover(dashboardViewModel: dashboardViewModel)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    private func ensurePopover(dashboardViewModel: DashboardViewModel) -> NSPopover {
        if let existing = popover {
            return existing
        }

        let newPopover = NSPopover()
        newPopover.behavior = .transient
        newPopover.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        newPopover.appearance = NSAppearance(named: .darkAqua)

        let rootView = MenuBarPopoverView(
            dashboardViewModel: dashboardViewModel,
            onOpenMainWindow: { [weak self] in
                self?.closePopover()
                self?.onOpenMainWindow?()
            },
            onOpenSettings: { [weak self] in
                self?.closePopover()
                self?.onOpenSettings?()
            },
            onQuit: {
                NSApp.terminate(nil)
            }
        )

        let hostingController = NSHostingController(rootView: rootView)
        hostingController.sizingOptions = .preferredContentSize
        newPopover.contentViewController = hostingController
        popover = newPopover
        return newPopover
    }

    private func closePopover() {
        popover?.performClose(nil)
    }

    private func showContextMenu(from button: NSStatusBarButton) {
        let menu = NSMenu()

        let openItem = NSMenuItem(
            title: L10n.text("Otwórz MacPulse", en: "Open MacPulse"),
            action: #selector(openMainWindowAction),
            keyEquivalent: ""
        )
        openItem.target = self
        menu.addItem(openItem)

        let settingsItem = NSMenuItem(
            title: L10n.text("Ustawienia…", en: "Settings…"),
            action: #selector(openSettingsAction),
            keyEquivalent: ","
        )
        settingsItem.target = self
        menu.addItem(settingsItem)

        if let settings = observedSettings {
            let target = settings.appearanceMode.next
            let modeItem = NSMenuItem(
                title: L10n.text("Tryb: \(target.title)", en: "Mode: \(target.title)"),
                action: #selector(toggleAppearanceAction),
                keyEquivalent: ""
            )
            modeItem.target = self
            modeItem.image = NSImage(systemSymbolName: target.systemImage, accessibilityDescription: nil)
            menu.addItem(modeItem)
        }

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: L10n.text("Zakończ MacPulse", en: "Quit MacPulse"),
            action: #selector(quitAppAction),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        menu.popUp(
            positioning: nil,
            at: NSPoint(x: 0, y: button.bounds.height + 4),
            in: button
        )
    }

    @objc
    private func openMainWindowAction() {
        closePopover()
        onOpenMainWindow?()
    }

    @objc
    private func openSettingsAction() {
        closePopover()
        onOpenSettings?()
    }

    @objc
    private func toggleAppearanceAction() {
        guard let settings = observedSettings else { return }
        settings.appearanceMode = settings.appearanceMode.next
    }

    @objc
    private func quitAppAction() {
        NSApp.terminate(nil)
    }
}
