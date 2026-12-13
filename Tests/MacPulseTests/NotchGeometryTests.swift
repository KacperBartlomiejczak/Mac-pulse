import CoreGraphics
import MacPulseCore
import Testing

@Suite("NotchGeometry positioning")
struct NotchGeometryTests {
    @Test("Centers compact notch flush against the top of a notch display")
    func centersCompactOnNotchDisplay() {
        let geometry = NotchGeometry(hasHardwareNotch: true, safeAreaTop: 38)
        let screenFrame = CGRect(x: 0, y: 0, width: 1728, height: 1117)

        let frame = geometry.panelFrame(on: screenFrame, for: .compact, shadowPadding: 16)

        #expect(frame.width == NotchGeometry.compactNotchWidth + 32)
        let expectedHeight: CGFloat = 54
        #expect(frame.height == expectedHeight)
        #expect(frame.maxY == screenFrame.maxY)
        #expect(frame.midX == screenFrame.midX)
    }

    @Test("Positions expanded notch cleanly on an offset secondary screen")
    func positionsExpandedOnOffsetScreen() {
        let geometry = NotchGeometry(hasHardwareNotch: false, safeAreaTop: 0)
        let screenFrame = CGRect(x: 1728, y: 100, width: 2560, height: 1440)

        let frame = geometry.panelFrame(on: screenFrame, for: .expanded, shadowPadding: 16)

        #expect(frame.width == NotchGeometry.expandedWidth + 32)
        #expect(frame.height == NotchGeometry.expandedHeight + 16)
        #expect(frame.maxY == screenFrame.maxY)
        #expect(frame.midX == screenFrame.midX)
    }

    @Test("Uses smaller center gap when hardware notch is absent")
    func usesSmallerGapWithoutHardwareNotch() {
        let notchGeo = NotchGeometry(hasHardwareNotch: true, safeAreaTop: 34)
        let flatGeo = NotchGeometry(hasHardwareNotch: false, safeAreaTop: 0)

        #expect(notchGeo.centerGapWidth == NotchGeometry.hardwareNotchGapWidth)
        #expect(flatGeo.centerGapWidth == NotchGeometry.noNotchGapWidth)
        #expect(flatGeo.compactSize.width == NotchGeometry.compactNoNotchWidth)
    }
}
