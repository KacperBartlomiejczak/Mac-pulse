import Foundation
import Observation

@MainActor
@Observable
public final class WidgetSettingsStore {
    public var enabledMenuBarWidgets: Set<WidgetMetricKind> {
        didSet { persistMenuBarWidgets() }
    }

    public var menuBarValueFormat: MenuBarValueFormat {
        didSet {
            guard oldValue != menuBarValueFormat else { return }
            userDefaults.set(menuBarValueFormat.rawValue, forKey: Keys.menuBarValueFormat)
        }
    }

    public var menuBarTextPosition: MenuBarTextPosition {
        didSet {
            guard oldValue != menuBarTextPosition else { return }
            userDefaults.set(menuBarTextPosition.rawValue, forKey: Keys.menuBarTextPosition)
        }
    }

    public var menuBarDisplayStyle: MenuBarDisplayStyle {
        didSet {
            guard oldValue != menuBarDisplayStyle else { return }
            userDefaults.set(menuBarDisplayStyle.rawValue, forKey: Keys.menuBarDisplayStyle)
        }
    }

    public var appearanceMode: AppearanceMode {
        didSet {
            guard oldValue != appearanceMode else { return }
            userDefaults.set(appearanceMode.rawValue, forKey: AppearanceMode.defaultsKey)
        }
    }

    public var appLanguage: AppLanguage {
        didSet {
            guard oldValue != appLanguage else { return }
            userDefaults.set(appLanguage.rawValue, forKey: AppLanguage.defaultsKey)
        }
    }

    public var isNotchEnabled: Bool {
        didSet {
            guard oldValue != isNotchEnabled else { return }
            userDefaults.set(isNotchEnabled, forKey: Keys.isNotchEnabled)
        }
    }

    public var areNotchAlertsEnabled: Bool {
        didSet {
            guard oldValue != areNotchAlertsEnabled else { return }
            userDefaults.set(areNotchAlertsEnabled, forKey: Keys.areNotchAlertsEnabled)
        }
    }

    private let userDefaults: UserDefaults

    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults

        if let storedMenuBar = userDefaults.stringArray(forKey: Keys.enabledMenuBarWidgets) {
            self.enabledMenuBarWidgets = Set(storedMenuBar.compactMap(WidgetMetricKind.init(rawValue:)))
        } else {
            self.enabledMenuBarWidgets = Set(WidgetMetricKind.allCases)
        }

        if let rawFormat = userDefaults.string(forKey: Keys.menuBarValueFormat),
           let format = MenuBarValueFormat(rawValue: rawFormat) {
            self.menuBarValueFormat = format
        } else {
            self.menuBarValueFormat = .percentage
        }

        if let rawMode = userDefaults.string(forKey: AppearanceMode.defaultsKey),
           let mode = AppearanceMode(rawValue: rawMode) {
            self.appearanceMode = mode
        } else {
            self.appearanceMode = .translucent
        }

        if let rawLang = userDefaults.string(forKey: AppLanguage.defaultsKey),
           let language = AppLanguage(rawValue: rawLang) {
            self.appLanguage = language
        } else {
            self.appLanguage = .english
        }

        if let rawPosition = userDefaults.string(forKey: Keys.menuBarTextPosition),
           let position = MenuBarTextPosition(rawValue: rawPosition) {
            self.menuBarTextPosition = position
        } else {
            self.menuBarTextPosition = .leading
        }

        if let rawStyle = userDefaults.string(forKey: Keys.menuBarDisplayStyle),
           let style = MenuBarDisplayStyle(rawValue: rawStyle) {
            self.menuBarDisplayStyle = style
        } else {
            self.menuBarDisplayStyle = .compactText
        }

        if userDefaults.object(forKey: Keys.isNotchEnabled) != nil {
            self.isNotchEnabled = userDefaults.bool(forKey: Keys.isNotchEnabled)
        } else {
            self.isNotchEnabled = true
        }

        if userDefaults.object(forKey: Keys.areNotchAlertsEnabled) != nil {
            self.areNotchAlertsEnabled = userDefaults.bool(forKey: Keys.areNotchAlertsEnabled)
        } else {
            self.areNotchAlertsEnabled = true
        }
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

    public func enableAllMenuBarWidgets() {
        let all = Set(WidgetMetricKind.allCases)
        guard enabledMenuBarWidgets != all else { return }
        enabledMenuBarWidgets = all
    }

    public func disableAllMenuBarWidgets() {
        guard !enabledMenuBarWidgets.isEmpty else { return }
        enabledMenuBarWidgets = []
    }

    public var hasAnyMenuBarWidget: Bool {
        !enabledMenuBarWidgets.isEmpty
    }

    private func persistMenuBarWidgets() {
        let values = enabledMenuBarWidgets.map(\.rawValue).sorted()
        userDefaults.set(values, forKey: Keys.enabledMenuBarWidgets)
    }

    private enum Keys {
        static let enabledMenuBarWidgets = "MacPulse.widgets.menuBar.enabled"
        static let menuBarValueFormat = "MacPulse.widgets.menuBar.valueFormat"
        static let menuBarTextPosition = "MacPulse.widgets.menuBar.textPosition"
        static let menuBarDisplayStyle = "MacPulse.widgets.menuBar.displayStyle"
        static let isNotchEnabled = "MacPulse.notch.enabled"
        static let areNotchAlertsEnabled = "MacPulse.notch.alertsEnabled"
    }
}
