import AppKit
import Foundation

public enum MenuBarSparklineRenderer {
    public static let defaultSize = NSSize(width: 26, height: 14)
    public static let maxSampleCount = 16

    /// Normalizes the trailing `maxSamples` values into `0.0...1.0`.
    /// When `fixedMax` is provided (e.g. `100` for percentages), values are scaled against `0...fixedMax`.
    /// Otherwise values auto-scale against the peak value in the window (with a minimum floor of `1.0`).
    public static func normalizedSamples(
        from values: [Double],
        maxSamples: Int = maxSampleCount,
        fixedMax: Double? = nil
    ) -> [Double] {
        guard maxSamples > 0 else { return [] }
        let slice = values.suffix(maxSamples)
        guard !slice.isEmpty else { return [] }

        let upperBound: Double
        if let fixedMax, fixedMax > 0 {
            upperBound = fixedMax
        } else {
            upperBound = max(slice.max() ?? 1.0, 1.0)
        }

        return slice.map { raw in
            let clamped = max(0, raw)
            return min(clamped / upperBound, 1.0)
        }
    }

    /// Quantizes normalized samples into discrete integer steps (0...12) for cheap equality checks
    /// so the Menu Bar avoids redundant redraws when the sparkline hasn't visibly changed.
    public static func quantizedSignature(
        from values: [Double],
        maxSamples: Int = maxSampleCount,
        fixedMax: Double? = nil
    ) -> [Int] {
        normalizedSamples(from: values, maxSamples: maxSamples, fixedMax: fixedMax)
            .map { Int(($0 * 12.0).rounded()) }
    }

    /// Renders a crisp template `NSImage` sparkline that automatically adapts to macOS dark/light Menu Bar.
    public static func renderTemplateImage(
        values: [Double],
        fixedMax: Double? = nil,
        size: NSSize = defaultSize
    ) -> NSImage {
        let normalized = normalizedSamples(from: values, fixedMax: fixedMax)
        let image = NSImage(size: size, flipped: false) { bounds in
            let insetRect = bounds.insetBy(dx: 1.5, dy: 2.0)
            guard insetRect.width > 1, insetRect.height > 1 else { return true }

            // Subtle baseline
            let baseline = NSBezierPath()
            baseline.move(to: NSPoint(x: insetRect.minX, y: insetRect.minY))
            baseline.line(to: NSPoint(x: insetRect.maxX, y: insetRect.minY))
            baseline.lineWidth = 0.75
            NSColor.black.withAlphaComponent(0.35).setStroke()
            baseline.stroke()

            let samples: [Double]
            if normalized.isEmpty {
                samples = [0.05, 0.05]
            } else if normalized.count == 1 {
                samples = [normalized[0], normalized[0]]
            } else {
                samples = normalized
            }

            let stepX = insetRect.width / CGFloat(max(samples.count - 1, 1))
            let linePath = NSBezierPath()
            let fillPath = NSBezierPath()

            for (index, value) in samples.enumerated() {
                let x = insetRect.minX + CGFloat(index) * stepX
                let y = insetRect.minY + CGFloat(value) * insetRect.height
                let point = NSPoint(x: x, y: y)

                if index == 0 {
                    linePath.move(to: point)
                    fillPath.move(to: NSPoint(x: x, y: insetRect.minY))
                    fillPath.line(to: point)
                } else {
                    linePath.line(to: point)
                    fillPath.line(to: point)
                }
            }

            if let lastX = samples.indices.last.map({ insetRect.minX + CGFloat($0) * stepX }) {
                fillPath.line(to: NSPoint(x: lastX, y: insetRect.minY))
                fillPath.close()
                NSColor.black.withAlphaComponent(0.22).setFill()
                fillPath.fill()
            }

            linePath.lineWidth = 1.4
            linePath.lineJoinStyle = .round
            linePath.lineCapStyle = .round
            NSColor.black.setStroke()
            linePath.stroke()

            return true
        }
        image.isTemplate = true
        return image
    }
}
