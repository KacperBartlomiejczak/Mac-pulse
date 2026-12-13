import CoreGraphics
import MacPulseCore
import Testing

@Suite("NotchGeometry positioning")
struct NotchGeometryTests {
    @Test("Centers compact notch flush against the top with full ear clearance outside hardware notch")
    func centersCompactOnNotchDisplay() {
        let geometry = NotchGeometry(hasHardwareNotch: true, safeAreaTop: 38, hardwareNotchWidth: 206)
        let screenFrame = CGRect(x: 0, y: 0, width: 1470, height: 956)

        let frame = geometry.panelFrame(on: screenFrame, for: .compact, shadowPadding: 16)

        let expectedCenterGap: CGFloat = 206 + NotchGeometry.notchSideBreathingRoom
        let expectedCompactWidth: CGFloat = ceil((expectedCenterGap + NotchGeometry.compactEarWidth * 2) / 4.0) * 4.0
        let expectedHeight: CGFloat = 38 + 16

        #expect(geometry.centerGapWidth == expectedCenterGap)
        #expect(geometry.compactSize.width == expectedCompactWidth)
        #expect(frame.width == expectedCompactWidth + 32)
        #expect(frame.height == expectedHeight)
        #expect(frame.maxY == screenFrame.maxY)
        #expect(frame.midX == screenFrame.midX)
    }

    @Test("Positions expanded notch cleanly on an offset secondary screen")
    func positionsExpandedOnOffsetScreen() {
        let geometry = NotchGeometry(hasHardwareNotch: false, safeAreaTop: 0)
        let screenFrame = CGRect(x: 1728, y: 100, width: 2560, height: 1440)

        let frame = geometry.panelFrame(on: screenFrame, for: .expanded, shadowPadding: 16)

        #expect(frame.width == NotchGeometry.minExpandedWidth + 32)
        #expect(frame.height == NotchGeometry.expandedHeight + 16)
        #expect(frame.maxY == screenFrame.maxY)
        #expect(frame.midX == screenFrame.midX)
    }

    @Test("Uses smaller center gap when hardware notch is absent")
    func usesSmallerGapWithoutHardwareNotch() {
        let notchGeo = NotchGeometry(hasHardwareNotch: true, safeAreaTop: 34, hardwareNotchWidth: 212)
        let flatGeo = NotchGeometry(hasHardwareNotch: false, safeAreaTop: 0)

        #expect(notchGeo.centerGapWidth == 212 + NotchGeometry.notchSideBreathingRoom)
        #expect(flatGeo.centerGapWidth == NotchGeometry.noNotchGapWidth)
        #expect(flatGeo.compactSize.width == NotchGeometry.compactNoNotchWidth)
    }
}
