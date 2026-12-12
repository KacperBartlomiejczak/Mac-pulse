import CoreGraphics
import Foundation
import Observation

@MainActor
@Observable
public final class WidgetSettingsStore {
    public static let minOpacity: Double = 0.45
    public static let maxOpacity: Double = 1.0

    public var enabledDesktopWidgets: Set<WidgetMetricKind> {
        didSet { persistDesktopWidgets() }
    }

    public var enabledMenuBarWidgets: Set<WidgetMetricKind> {
        didSet { persistMenuBarWidgets() }
    }

    public var placementMode: DesktopWidgetPlacementMode {
        didSet { userDefaults.set(placementMode.rawValue, forKey: Keys.placementMode) }
    }

    public var widgetStyle: DesktopWidgetStyle {
        didSet { userDefaults.set(widgetStyle.rawValue, forKey: Keys.widgetStyle) }
    }

    public var isPositionLocked: Bool {
        didSet { userDefaults.set(isPositionLocked, forKey: Keys.isPositionLocked) }
    }

    public var widgetOpacity: Double {
        didSet {
            let clamped = Self.clampOpacity(widgetOpacity)
            if clamped != widgetOpacity {
                widgetOpacity = clamped
                return
            }
            userDefaults.set(clamped, forKey: Keys.widgetOpacity)
        }
    }

    public private(set) var widgetPositions: [WidgetMetricKind: WidgetPoint]
    public private(set) var layoutResetRevision: Int = 0

    private let userDefaults: UserDefaults

    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults

        if let storedDesktop = userDefaults.stringArray(forKey: Keys.enabledDesktopWidgets) {
            self.enabledDesktopWidgets = Set(storedDesktop.compactMap(WidgetMetricKind.init(rawValue:)))
        } else {
            self.enabledDesktopWidgets = []
        }

        if let storedMenuBar = userDefaults.stringArray(forKey: Keys.enabledMenuBarWidgets) {
            self.enabledMenuBarWidgets = Set(storedMenuBar.compactMap(WidgetMetricKind.init(rawValue:)))
        } else {
            self.enabledMenuBarWidgets = Set(WidgetMetricKind.allCases)
        }

        if let rawPlacement = userDefaults.string(forKey: Keys.placementMode),
           let mode = DesktopWidgetPlacementMode(rawValue: rawPlacement) {
            self.placementMode = mode
        } else {
            self.placementMode = .desktop
        }

        if let rawStyle = userDefaults.string(forKey: Keys.widgetStyle),
           let style = DesktopWidgetStyle(rawValue: rawStyle) {
            self.widgetStyle = style
        } else {
            self.widgetStyle = .detailed
        }

        self.isPositionLocked = userDefaults.bool(forKey: Keys.isPositionLocked)

        if userDefaults.object(forKey: Keys.widgetOpacity) != nil {
            self.widgetOpacity = Self.clampOpacity(userDefaults.double(forKey: Keys.widgetOpacity))
        } else {
            self.widgetOpacity = 0.92
        }

        if let data = userDefaults.data(forKey: Keys.widgetPositions),
           let decoded = try? JSONDecoder().decode([String: WidgetPoint].self, from: data) {
            var restored: [WidgetMetricKind: WidgetPoint] = [:]
            for (rawKey, point) in decoded {
                if let kind = WidgetMetricKind(rawValue: rawKey) {
                    restored[kind] = point
                }
            }
            self.widgetPositions = restored
        } else {
            self.widgetPositions = [:]
        }
    }

    public func isDesktopWidgetEnabled(_ kind: WidgetMetricKind) -> Bool {
        enabledDesktopWidgets.contains(kind)
    }

    public func setDesktopWidget(_ kind: WidgetMetricKind, enabled: Bool) {
        guard enabledDesktopWidgets.contains(kind) != enabled else { return }
        if enabled {
            enabledDesktopWidgets.insert(kind)
        } else {
            enabledDesktopWidgets.remove(kind)
        }
    }

    public func toggleDesktopWidget(_ kind: WidgetMetricKind) {
        setDesktopWidget(kind, enabled: !isDesktopWidgetEnabled(kind))
    }

    public func enableAllDesktopWidgets() {
        let all = Set(WidgetMetricKind.allCases)
        guard enabledDesktopWidgets != all else { return }
        enabledDesktopWidgets = all
    }

    public func disableAllDesktopWidgets() {
        guard !enabledDesktopWidgets.isEmpty else { return }
        enabledDesktopWidgets = []
    }

    public func isMenuBarWidgetEnabled(_ kind: WidgetMetricKind) -> Bool {
        enabledMenuBarWidgets.contains(kind)
    }

    public func setMenuBarWidget(_ kind: WidgetMetricKind, enabled: Bool) {
        guard enabledMenuBarWidgets.contains(kind) != enabled else { return }
        if enabled {
            enabledMenuBarWidgets.insert(kind)
        } else {
            enabledMenuBarWidgets.remove(kind)
        }
    }

    public func toggleMenuBarWidget(_ kind: WidgetMetricKind) {
        setMenuBarWidget(kind, enabled: !isMenuBarWidgetEnabled(kind))
    }

    public var hasAnyMenuBarWidget: Bool {
        !enabledMenuBarWidgets.isEmpty
    }

    public func savePosition(_ origin: CGPoint, for kind: WidgetMetricKind) {
        widgetPositions[kind] = WidgetPoint(origin)
        persistPositions()
    }

    public func resetPositions() {
        widgetPositions = [:]
        persistPositions()
        layoutResetRevision += 1
    }

    public func origin(for kind: WidgetMetricKind, in visibleFrame: CGRect) -> CGPoint {
        let size = widgetStyle.panelSize
        if let saved = widgetPositions[kind] {
            return clampOrigin(saved.cgPoint, widgetSize: size, in: visibleFrame)
        }
        return defaultOrigin(for: kind, widgetSize: size, in: visibleFrame)
    }

    public func defaultOrigin(
        for kind: WidgetMetricKind,
        widgetSize: CGSize? = nil,
        in visibleFrame: CGRect
    ) -> CGPoint {
        let size = widgetSize ?? widgetStyle.panelSize
        let margin: CGFloat = 20
        let spacing: CGFloat = 12
        let index = WidgetMetricKind.allCases.firstIndex(of: kind) ?? 0

        let x = visibleFrame.maxX - size.width - margin
        let y = visibleFrame.maxY - margin - size.height - CGFloat(index) * (size.height + spacing)

        return clampOrigin(CGPoint(x: x, y: y), widgetSize: size, in: visibleFrame)
    }

    private func clampOrigin(_ origin: CGPoint, widgetSize: CGSize, in visibleFrame: CGRect) -> CGPoint {
        let minX = visibleFrame.minX
        let maxX = max(visibleFrame.minX, visibleFrame.maxX - widgetSize.width)
        let minY = visibleFrame.minY
        let maxY = max(visibleFrame.minY, visibleFrame.maxY - widgetSize.height)

        let clampedX = min(max(origin.x, minX), maxX)
        let clampedY = min(max(origin.y, minY), maxY)
        return CGPoint(x: clampedX, y: clampedY)
    }

    private static func clampOpacity(_ value: Double) -> Double {
        min(max(value, minOpacity), maxOpacity)
    }

    private func persistDesktopWidgets() {
        let values = enabledDesktopWidgets.map(\.rawValue).sorted()
        userDefaults.set(values, forKey: Keys.enabledDesktopWidgets)
    }

    private func persistMenuBarWidgets() {
        let values = enabledMenuBarWidgets.map(\.rawValue).sorted()
        userDefaults.set(values, forKey: Keys.enabledMenuBarWidgets)
    }

    private func persistPositions() {
        let rawDict = Dictionary(uniqueKeysWithValues: widgetPositions.map { ($0.key.rawValue, $0.value) })
        if let encoded = try? JSONEncoder().encode(rawDict) {
            userDefaults.set(encoded, forKey: Keys.widgetPositions)
        }
    }

    private enum Keys {
        static let enabledDesktopWidgets = "MacPulse.widgets.desktop.enabled"
        static let enabledMenuBarWidgets = "MacPulse.widgets.menuBar.enabled"
        static let placementMode = "MacPulse.widgets.desktop.placementMode"
        static let widgetStyle = "MacPulse.widgets.desktop.style"
        static let isPositionLocked = "MacPulse.widgets.desktop.positionLocked"
        static let widgetOpacity = "MacPulse.widgets.desktop.opacity"
        static let widgetPositions = "MacPulse.widgets.desktop.positions"
    }
}
