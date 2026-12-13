import CoreGraphics

public struct NotchGeometry: Sendable, Equatable {
    public static let shadowPadding: CGFloat = 16
    public static let floatingTopPadding: CGFloat = 8
    public static let floatingTopMargin: CGFloat = 12
    public static let minExpandedWidth: CGFloat = 460
    public static let expandedHeight: CGFloat = 228
    public static let compactNoNotchWidth: CGFloat = 248
    public static let defaultCompactHeight: CGFloat = 34
    public static let defaultHardwareNotchWidth: CGFloat = 212
    public static let notchSideBreathingRoom: CGFloat = 12
    public static let compactEarWidth: CGFloat = 82
    public static let noNotchGapWidth: CGFloat = 16
    public static let compactAlertExtraHeight: CGFloat = 40
    public static let expandedAlertExtraHeight: CGFloat = 44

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

    public var isFloatingCapsule: Bool {
        !hasHardwareNotch
    }

    public var topContentPadding: CGFloat {
        isFloatingCapsule ? Self.floatingTopPadding : 0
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

    public func contentSize(
        for mode: NotchDisplayMode,
        hasActiveAlert: Bool = false
    ) -> CGSize {
        switch mode {
        case .compact:
            let base = compactSize
            guard hasActiveAlert else { return base }
            let alertWidth = hasHardwareNotch ? base.width : max(base.width, 312)
            return CGSize(width: alertWidth, height: base.height + Self.compactAlertExtraHeight)
        case .expanded:
            let base = expandedSize
            guard hasActiveAlert else { return base }
            return CGSize(width: base.width, height: base.height + Self.expandedAlertExtraHeight)
        }
    }

    public func panelFrame(
        on screenFrame: CGRect,
        visibleFrame: CGRect? = nil,
        for mode: NotchDisplayMode,
        hasActiveAlert: Bool = false,
        shadowPadding: CGFloat = NotchGeometry.shadowPadding
    ) -> CGRect {
        let content = contentSize(for: mode, hasActiveAlert: hasActiveAlert)
        let totalWidth = content.width + shadowPadding * 2

        if hasHardwareNotch {
            let totalHeight = content.height + shadowPadding
            let x = screenFrame.origin.x + (screenFrame.width - totalWidth) / 2.0
            let y = screenFrame.origin.y + screenFrame.height - totalHeight
            return CGRect(x: x, y: y, width: totalWidth, height: totalHeight)
        } else {
            let anchorFrame = visibleFrame ?? screenFrame
            let totalHeight = content.height + Self.floatingTopPadding + shadowPadding
            let x = anchorFrame.origin.x + (anchorFrame.width - totalWidth) / 2.0
            let visualTopY = anchorFrame.maxY - Self.floatingTopMargin
            let panelMaxY = visualTopY + Self.floatingTopPadding
            let y = panelMaxY - totalHeight
            return CGRect(x: x, y: y, width: totalWidth, height: totalHeight)
        }
    }

    private static func roundUpToGrid(_ value: CGFloat) -> CGFloat {
        ceil(value / 4.0) * 4.0
    }
}
