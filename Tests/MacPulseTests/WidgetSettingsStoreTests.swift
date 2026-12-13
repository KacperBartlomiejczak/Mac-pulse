import AppKit
import Foundation
import MacPulseCore
import Observation
import Synchronization
import Testing

@Suite("WidgetSettingsStore Tests")
@MainActor
struct WidgetSettingsStoreTests {
    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "com.macpulse.tests.widgets.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    @Test("Default settings enable all Menu Bar items with percentage format and leading text")
    func defaultValues() {
        let defaults = makeIsolatedDefaults()
        let store = WidgetSettingsStore(userDefaults: defaults)

        #expect(store.enabledMenuBarWidgets == Set(WidgetMetricKind.allCases))
        #expect(store.hasAnyMenuBarWidget)
        #expect(store.menuBarValueFormat == .percentage)
        #expect(store.menuBarTextPosition == .leading)
        #expect(store.menuBarDisplayStyle == .compactText)
    }

    @Test("Menu Bar toggles, format, and text position persist across store instances")
    func persistsMenuBarPreferences() {
        let defaults = makeIsolatedDefaults()
        let store = WidgetSettingsStore(userDefaults: defaults)

        store.setMenuBarWidget(.disk, enabled: false)
        store.menuBarValueFormat = .capacity
        store.menuBarTextPosition = .trailing
        store.menuBarDisplayStyle = .sparkline

        let reloaded = WidgetSettingsStore(userDefaults: defaults)

        #expect(reloaded.isMenuBarWidgetEnabled(.disk) == false)
        #expect(reloaded.isMenuBarWidgetEnabled(.cpu))
        #expect(reloaded.menuBarValueFormat == .capacity)
        #expect(reloaded.menuBarTextPosition == .trailing)
        #expect(reloaded.menuBarDisplayStyle == .sparkline)
    }

    @Test("Appearance mode defaults to minimalist (translucent) and persists across store instances")
    func appearanceModePersists() {
        let defaults = makeIsolatedDefaults()
        let store = WidgetSettingsStore(userDefaults: defaults)
        #expect(store.appearanceMode == .translucent)

        store.appearanceMode = .gaming
        let reloaded = WidgetSettingsStore(userDefaults: defaults)
        #expect(reloaded.appearanceMode == .gaming)
    }

    @Test("Appearance mode toggles and maps to the expected color scheme")
    func appearanceModeBehavior() {
        #expect(AppearanceMode.gaming.next == .translucent)
        #expect(AppearanceMode.translucent.next == .light)
        #expect(AppearanceMode.light.next == .gaming)
        #expect(AppearanceMode.gaming.preferredColorScheme == .dark)
        #expect(AppearanceMode.translucent.preferredColorScheme == nil)
        #expect(AppearanceMode.light.preferredColorScheme == .light)
        #expect(!AppearanceMode.gaming.isTranslucent)
        #expect(AppearanceMode.translucent.isTranslucent)
        #expect(AppearanceMode.light.isTranslucent)
    }

    @Test("Enable and disable all Menu Bar widgets updates set cleanly")
    func enableAndDisableAllMenuBarWidgets() {
        let defaults = makeIsolatedDefaults()
        let store = WidgetSettingsStore(userDefaults: defaults)

        store.disableAllMenuBarWidgets()
        #expect(store.enabledMenuBarWidgets.isEmpty)
        #expect(store.hasAnyMenuBarWidget == false)

        store.enableAllMenuBarWidgets()
        #expect(store.enabledMenuBarWidgets == Set(WidgetMetricKind.allCases))
        #expect(store.hasAnyMenuBarWidget)
    }

    @Test("MenuBarTextPosition maps to expected NSControl.ImagePosition")
    func textPositionMapsToImagePosition() {
        #expect(MenuBarTextPosition.leading.buttonImagePosition == .imageTrailing)
        #expect(MenuBarTextPosition.trailing.buttonImagePosition == .imageLeading)
    }

    @Test("No-op Menu Bar updates do not trigger redundant observation notifications")
    func noOpUpdatesDoNotTriggerObservation() {
        let defaults = makeIsolatedDefaults()
        let store = WidgetSettingsStore(userDefaults: defaults)

        let didChange = Mutex(false)
        withObservationTracking {
            _ = store.isMenuBarWidgetEnabled(.cpu)
        } onChange: {
            didChange.withLock { $0 = true }
        }

        store.setMenuBarWidget(.cpu, enabled: true)
        #expect(didChange.withLock { $0 } == false)

        store.setMenuBarWidget(.cpu, enabled: false)
        #expect(didChange.withLock { $0 } == true)
    }

    @Test("App language defaults to English and persists across store instances")
    func appLanguagePersists() {
        let defaults = makeIsolatedDefaults()
        let store = WidgetSettingsStore(userDefaults: defaults)
        #expect(store.appLanguage == .english)

        store.appLanguage = .polish
        let reloaded = WidgetSettingsStore(userDefaults: defaults)
        #expect(reloaded.appLanguage == .polish)
    }
}
