import AppKit
import Foundation
import MacPulseCore
import Testing

@Suite("MenuBarSparklineRenderer & Fixed Width")
struct MenuBarSparklineRendererTests {
    @Test("Normalizes percentage samples against fixed 0...100 range and clamps out-of-bounds")
    func normalizesWithFixedMax() {
        let samples = MenuBarSparklineRenderer.normalizedSamples(
            from: [-10, 0, 25, 50, 100, 140],
            maxSamples: 10,
            fixedMax: 100
        )

        #expect(samples == [0.0, 0.0, 0.25, 0.5, 1.0, 1.0])
    }

    @Test("Auto-scales throughput samples against window peak with minimum floor of 1.0")
    func autoScalesDynamicRange() {
        let burst = MenuBarSparklineRenderer.normalizedSamples(
            from: [0, 5, 10, 20],
            maxSamples: 10,
            fixedMax: nil
        )
        #expect(burst == [0.0, 0.25, 0.5, 1.0])

        let quiet = MenuBarSparklineRenderer.normalizedSamples(
            from: [0, 0.2, 0.5],
            maxSamples: 10,
            fixedMax: nil
        )
        #expect(quiet == [0.0, 0.2, 0.5])
    }

    @Test("Truncates to the most recent maxSamples entries")
    func truncatesToTrailingWindow() {
        let input = (1...24).map { Double($0) }
        let samples = MenuBarSparklineRenderer.normalizedSamples(
            from: input,
            maxSamples: 4,
            fixedMax: 24
        )

        #expect(samples.count == 4)
        #expect(samples == [21.0 / 24.0, 22.0 / 24.0, 23.0 / 24.0, 1.0])
    }

    @Test("Renders a template NSImage with expected dimensions")
    func rendersTemplateImage() {
        let image = MenuBarSparklineRenderer.renderTemplateImage(
            values: [10, 35, 60, 42, 88],
            fixedMax: 100
        )

        #expect(image.isTemplate)
        #expect(image.size == MenuBarSparklineRenderer.defaultSize)
    }

    @Test("Sparkline display style allocates wider fixed slot than compact icon style")
    @MainActor
    func sparklineAllocatesWiderFixedSlot() {
        let compactWidth = MenuBarStatusManager.fixedLength(
            for: .cpu,
            format: .percentage,
            displayStyle: .compactText
        )
        let sparklineWidth = MenuBarStatusManager.fixedLength(
            for: .cpu,
            format: .percentage,
            displayStyle: .sparkline
        )

        #expect(sparklineWidth > compactWidth)
    }
}
