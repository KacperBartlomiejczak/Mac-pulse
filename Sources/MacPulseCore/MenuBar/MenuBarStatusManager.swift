import AppKit
import Observation

@MainActor
public final class MenuBarStatusManager: NSObject {
    private struct RenderedItemState: Equatable {
        let text: String
        let format: MenuBarValueFormat
        let position: MenuBarTextPosition
    }

    private var statusItems: [WidgetMetricKind: NSStatusItem] = [:]
    private var renderedStates: [WidgetMetricKind: RenderedItemState] = [:]
    private var cachedIcons: [WidgetMetricKind: NSImage] = [:]
    private var fallbackItem: NSStatusItem?
    private var isObserving = false

    private weak var observedSettings: WidgetSettingsStore?
    private weak var observedDashboard: DashboardViewModel?
    private var onOpenMainWindow: (() -> Void)?
    private var onOpenSettings: (() -> Void)?

    public static let titleFont = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
    private static let iconConfig = NSImage.SymbolConfiguration(pointSize: 13, weight: .medium)
    private static let iconSlotWidth: CGFloat = 18
    private static let horizontalPadding: CGFloat = 14

    public override init() {
        super.init()
    }

    public static func fixedLength(
        for kind: WidgetMetricKind,
        format: MenuBarValueFormat
    ) -> CGFloat {
        let template = "\(MenuBarMetricFormatter.sizingTemplate(for: kind, format: format)) "
        let textWidth = ceil((template as NSString).size(withAttributes: [.font: titleFont]).width)
        return textWidth + iconSlotWidth + horizontalPadding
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
        for item in statusItems.values {
            NSStatusBar.system.removeStatusItem(item)
        }
        statusItems.removeAll()
        renderedStates.removeAll()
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
        let snapshot = dashboardViewModel.latestSnapshot

        // Remove disabled items
        for kind in Array(statusItems.keys) where !enabled.contains(kind) {
            if let item = statusItems.removeValue(forKey: kind) {
                NSStatusBar.system.removeStatusItem(item)
            }
            renderedStates.removeValue(forKey: kind)
        }

        if enabled.isEmpty {
            ensureFallbackItem()
            return
        }

        if let fallbackItem {
            NSStatusBar.system.removeStatusItem(fallbackItem)
            self.fallbackItem = nil
        }

        // Insert in reverse order so macOS places them left-to-right: CPU, RAM, Dysk, Sieć
        let orderedKinds = WidgetMetricKind.allCases.reversed()
        for kind in orderedKinds where enabled.contains(kind) {
            let item = statusItems[kind] ?? makeStatusItem(for: kind, format: format)
            statusItems[kind] = item
            updateStatusItem(
                item,
                kind: kind,
                snapshot: snapshot,
                format: format,
                textPosition: textPosition
            )
        }
    }

    private func makeStatusItem(
        for kind: WidgetMetricKind,
        format: MenuBarValueFormat
    ) -> NSStatusItem {
        let length = Self.fixedLength(for: kind, format: format)
        let item = NSStatusBar.system.statusItem(withLength: length)
        item.autosaveName = "MacPulse.MenuBar.\(kind.rawValue)"
        configureButtonTarget(item.button)
        if let button = item.button {
            button.image = icon(for: kind)
            button.imageHugsTitle = false
            button.lineBreakMode = .byClipping
        }
        return item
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
            button.toolTip = "MacPulse — kliknij, aby otworzyć"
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

    private func updateStatusItem(
        _ item: NSStatusItem,
        kind: WidgetMetricKind,
        snapshot: SystemSnapshot?,
        format: MenuBarValueFormat,
        textPosition: MenuBarTextPosition
    ) {
        guard let button = item.button else { return }

        let valueText = MenuBarMetricFormatter.label(
            for: kind,
            snapshot: snapshot,
            format: format
        )
        let nextState = RenderedItemState(
            text: valueText,
            format: format,
            position: textPosition
        )

        // Skip layout/redraw when nothing visible changed
        if renderedStates[kind] == nextState {
            return
        }

        let previousState = renderedStates[kind]
        renderedStates[kind] = nextState

        if previousState?.format != format {
            item.length = Self.fixedLength(for: kind, format: format)
        }

        if previousState?.position != textPosition {
            button.imagePosition = textPosition.buttonImagePosition
            button.alignment = (textPosition == .leading) ? .right : .left
            button.imageHugsTitle = false
        }

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.alignment = (textPosition == .leading) ? .right : .left
        paragraphStyle.lineBreakMode = .byClipping

        let spacedText = textPosition == .leading ? "\(valueText) " : " \(valueText)"
        let attributed = NSAttributedString(
            string: spacedText,
            attributes: [
                .font: Self.titleFont,
                .paragraphStyle: paragraphStyle
            ]
        )

        button.attributedTitle = attributed
        button.toolTip = "\(kind.title): \(valueText) — kliknij, aby otworzyć MacPulse"
    }

    @objc
    private func handleStatusItemClick(_ sender: NSStatusBarButton) {
        let eventType = NSApp.currentEvent?.type
        if eventType == .rightMouseUp {
            showContextMenu(from: sender)
        } else {
            onOpenMainWindow?()
        }
    }

    private func showContextMenu(from button: NSStatusBarButton) {
        let menu = NSMenu()

        let openItem = NSMenuItem(
            title: "Otwórz MacPulse",
            action: #selector(openMainWindowAction),
            keyEquivalent: ""
        )
        openItem.target = self
        menu.addItem(openItem)

        let settingsItem = NSMenuItem(
            title: "Ustawienia…",
            action: #selector(openSettingsAction),
            keyEquivalent: ","
        )
        settingsItem.target = self
        menu.addItem(settingsItem)

        if let settings = observedSettings {
            let target = settings.appearanceMode.next
            let modeItem = NSMenuItem(
                title: "Tryb: \(target.title)",
                action: #selector(toggleAppearanceAction),
                keyEquivalent: ""
            )
            modeItem.target = self
            modeItem.image = NSImage(systemSymbolName: target.systemImage, accessibilityDescription: nil)
            menu.addItem(modeItem)
        }

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "Zakończ MacPulse",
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
        onOpenMainWindow?()
    }

    @objc
    private func openSettingsAction() {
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
