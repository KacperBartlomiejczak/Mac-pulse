import CoreGraphics

public struct NotchGeometry: Sendable, Equatable {
    public static let shadowPadding: CGFloat = 16
    public static let minExpandedWidth: CGFloat = 460
    public static let expandedHeight: CGFloat = 228
    public static let compactNoNotchWidth: CGFloat = 248
    public static let defaultCompactHeight: CGFloat = 34
    public static let defaultHardwareNotchWidth: CGFloat = 212
    public static let notchSideBreathingRoom: CGFloat = 16
    public static let compactEarWidth: CGFloat = 100
    public static let noNotchGapWidth: CGFloat = 16

    public let hasHardwareNotch: Bool
    public let safeAreaTop: CGFloat
    public let hardwareNotchWidth: CGFloat

    public init(
        hasHardwareNotch: Bool,
        safeAreaTop: CGFloat,
        hardwareNotchWidth: CGFloat? = nil
    ) {
        self.hasHardwareNotch = hasHardwareNotch
        self.safeAreaTop = max(0, safeAreaTop)
        if hasHardwareNotch {
            let measured = hardwareNotchWidth ?? Self.defaultHardwareNotchWidth
            self.hardwareNotchWidth = measured > 0 ? measured : Self.defaultHardwareNotchWidth
        } else {
            self.hardwareNotchWidth = 0
        }
    }

    public var compactSize: CGSize {
        let width: CGFloat
        if hasHardwareNotch {
            let raw = centerGapWidth + (Self.compactEarWidth * 2)
            width = Self.roundUpToGrid(raw)
        } else {
            width = Self.compactNoNotchWidth
        }
        let height = hasHardwareNotch ? max(Self.defaultCompactHeight, safeAreaTop) : Self.defaultCompactHeight
        return CGSize(width: width, height: height)
    }

    public var expandedSize: CGSize {
        let minWidthForNotch = hasHardwareNotch
            ? Self.roundUpToGrid(hardwareNotchWidth + 240)
            : Self.minExpandedWidth
        let width = max(Self.minExpandedWidth, minWidthForNotch)
        return CGSize(width: width, height: Self.expandedHeight)
    }

    public var centerGapWidth: CGFloat {
        hasHardwareNotch ? (hardwareNotchWidth + Self.notchSideBreathingRoom) : Self.noNotchGapWidth
    }

    public var topHeaderHeight: CGFloat {
        hasHardwareNotch ? max(34, safeAreaTop) : 32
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

    private static func roundUpToGrid(_ value: CGFloat) -> CGFloat {
        ceil(value / 4.0) * 4.0
    }
}
