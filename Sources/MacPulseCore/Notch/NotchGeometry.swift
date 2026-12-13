import CoreGraphics

public struct NotchGeometry: Sendable, Equatable {
    public static let shadowPadding: CGFloat = 16
    public static let expandedWidth: CGFloat = 440
    public static let expandedHeight: CGFloat = 228
    public static let compactNotchWidth: CGFloat = 356
    public static let compactNoNotchWidth: CGFloat = 248
    public static let defaultCompactHeight: CGFloat = 34
    public static let hardwareNotchGapWidth: CGFloat = 176
    public static let noNotchGapWidth: CGFloat = 16

    public let hasHardwareNotch: Bool
    public let safeAreaTop: CGFloat

    public init(hasHardwareNotch: Bool, safeAreaTop: CGFloat) {
        self.hasHardwareNotch = hasHardwareNotch
        self.safeAreaTop = max(0, safeAreaTop)
    }

    public var compactSize: CGSize {
        let width = hasHardwareNotch ? Self.compactNotchWidth : Self.compactNoNotchWidth
        let height = hasHardwareNotch ? max(Self.defaultCompactHeight, safeAreaTop) : Self.defaultCompactHeight
        return CGSize(width: width, height: height)
    }

    public var expandedSize: CGSize {
        CGSize(width: Self.expandedWidth, height: Self.expandedHeight)
    }

    public var centerGapWidth: CGFloat {
        hasHardwareNotch ? Self.hardwareNotchGapWidth : Self.noNotchGapWidth
    }

    public var topHeaderHeight: CGFloat {
        hasHardwareNotch ? max(32, safeAreaTop) : 32
    }

    public func contentSize(for mode: NotchDisplayMode) -> CGSize {
        switch mode {
        case .compact:
            compactSize
        case .expanded:
            expandedSize
        }
    }

    public func panelFrame(
        on screenFrame: CGRect,
        for mode: NotchDisplayMode,
        shadowPadding: CGFloat = NotchGeometry.shadowPadding
    ) -> CGRect {
        let content = contentSize(for: mode)
        let totalWidth = content.width + shadowPadding * 2
        let totalHeight = content.height + shadowPadding

        let x = screenFrame.origin.x + (screenFrame.width - totalWidth) / 2.0
        let y = screenFrame.origin.y + screenFrame.height - totalHeight

        return CGRect(x: x, y: y, width: totalWidth, height: totalHeight)
    }
}
