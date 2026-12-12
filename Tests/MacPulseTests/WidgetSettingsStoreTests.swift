import AppKit
import CoreGraphics
import Foundation
import MacPulseCore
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

    @Test("Default settings initialize with all Menu Bar widgets enabled and no desktop widgets")
    func defaultValues() {
        let defaults = makeIsolatedDefaults()
        let store = WidgetSettingsStore(userDefaults: defaults)

        #expect(store.enabledDesktopWidgets.isEmpty)
        #expect(store.enabledMenuBarWidgets == Set(WidgetMetricKind.allCases))
        #expect(store.hasAnyMenuBarWidget)
        #expect(store.placementMode == .desktop)
        #expect(store.widgetStyle == .detailed)
        #expect(store.isPositionLocked == false)
        #expect(store.widgetOpacity == 0.92)
    }

    @Test("Toggling desktop and Menu Bar widgets persists across store instances")
    func persistsTogglesAndPreferences() {
        let defaults = makeIsolatedDefaults()
        let store = WidgetSettingsStore(userDefaults: defaults)

        store.setDesktopWidget(.cpu, enabled: true)
        store.setDesktopWidget(.network, enabled: true)
        store.setMenuBarWidget(.disk, enabled: false)
        store.placementMode = .floating
        store.widgetStyle = .compact
        store.isPositionLocked = true
        store.widgetOpacity = 0.75

        let reloaded = WidgetSettingsStore(userDefaults: defaults)

        #expect(reloaded.enabledDesktopWidgets == [.cpu, .network])
        #expect(reloaded.isDesktopWidgetEnabled(.cpu))
        #expect(reloaded.isDesktopWidgetEnabled(.memory) == false)
        #expect(reloaded.isMenuBarWidgetEnabled(.disk) == false)
        #expect(reloaded.isMenuBarWidgetEnabled(.cpu))
        #expect(reloaded.placementMode == .floating)
        #expect(reloaded.widgetStyle == .compact)
        #expect(reloaded.isPositionLocked)
        #expect(reloaded.widgetOpacity == 0.75)
    }

    @Test("Enable and disable all desktop widgets updates set cleanly")
    func enableAndDisableAllDesktopWidgets() {
        let defaults = makeIsolatedDefaults()
        let store = WidgetSettingsStore(userDefaults: defaults)

        store.enableAllDesktopWidgets()
        #expect(store.enabledDesktopWidgets == Set(WidgetMetricKind.allCases))

        store.disableAllDesktopWidgets()
        #expect(store.enabledDesktopWidgets.isEmpty)
    }

    @Test("Opacity is clamped to valid bounds")
    func opacityClamping() {
        let defaults = makeIsolatedDefaults()
        let store = WidgetSettingsStore(userDefaults: defaults)

        store.widgetOpacity = 0.1
        #expect(store.widgetOpacity == WidgetSettingsStore.minOpacity)

        store.widgetOpacity = 1.8
        #expect(store.widgetOpacity == WidgetSettingsStore.maxOpacity)
    }

    @Test("Default origins stack widgets neatly inside visible screen frame without overlap")
    func defaultOriginsStackCleanly() {
        let defaults = makeIsolatedDefaults()
        let store = WidgetSettingsStore(userDefaults: defaults)
        let screenFrame = CGRect(x: 0, y: 0, width: 1728, height: 1055)
        let size = store.widgetStyle.panelSize

        let origins = WidgetMetricKind.allCases.map { store.origin(for: $0, in: screenFrame) }

        for origin in origins {
            #expect(origin.x >= screenFrame.minX)
            #expect(origin.x + size.width <= screenFrame.maxX)
            #expect(origin.y >= screenFrame.minY)
            #expect(origin.y + size.height <= screenFrame.maxY)
        }

        // Verify vertical stacking (top to bottom) with no overlap
        for index in 1..<origins.count {
            #expect(origins[index].y + size.height <= origins[index - 1].y)
        }
    }

    @Test("Saved positions persist, clamp to visible frame, and clear on reset")
    func savedPositionsPersistAndReset() {
        let defaults = makeIsolatedDefaults()
        let store = WidgetSettingsStore(userDefaults: defaults)
        let screenFrame = CGRect(x: 0, y: 0, width: 1440, height: 900)

        store.savePosition(CGPoint(x: 120, y: 340), for: .memory)
        let reloaded = WidgetSettingsStore(userDefaults: defaults)
        #expect(reloaded.origin(for: .memory, in: screenFrame) == CGPoint(x: 120, y: 340))

        // Out-of-bounds position is clamped inside screenFrame
        reloaded.savePosition(CGPoint(x: 5000, y: -200), for: .cpu)
        let clamped = reloaded.origin(for: .cpu, in: screenFrame)
        #expect(clamped.x == screenFrame.maxX - reloaded.widgetStyle.panelSize.width)
        #expect(clamped.y == screenFrame.minY)

        let revisionBefore = reloaded.layoutResetRevision
        reloaded.resetPositions()
        #expect(reloaded.widgetPositions.isEmpty)
        #expect(reloaded.layoutResetRevision == revisionBefore + 1)
    }

    @Test("Placement mode exposes desktop level below normal and floating level above normal")
    func placementModeWindowLevels() {
        #expect(DesktopWidgetPlacementMode.desktop.windowLevel.rawValue < NSWindow.Level.normal.rawValue)
        #expect(DesktopWidgetPlacementMode.floating.windowLevel == .floating)
    }
}
