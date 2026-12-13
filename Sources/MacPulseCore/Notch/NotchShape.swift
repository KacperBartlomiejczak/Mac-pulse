import SwiftUI

public struct NotchShape: Shape {
    public var topCornerRadius: CGFloat
    public var bottomCornerRadius: CGFloat

    public init(topCornerRadius: CGFloat = 10, bottomCornerRadius: CGFloat = 14) {
        self.topCornerRadius = topCornerRadius
        self.bottomCornerRadius = bottomCornerRadius
    }

    public var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { .init(topCornerRadius, bottomCornerRadius) }
        set {
            topCornerRadius = newValue.first
            bottomCornerRadius = newValue.second
        }
    }

    public func path(in rect: CGRect) -> Path {
        guard rect.width > 0, rect.height > 0 else { return Path() }

        let topRadius = min(max(topCornerRadius, 0), rect.width / 4, rect.height / 2)
        let bottomRadius = min(max(bottomCornerRadius, 0), (rect.width - topRadius * 2) / 2, rect.height - topRadius)

        var path = Path()

        path.move(to: CGPoint(x: rect.minX, y: rect.minY))

        // Top-left concave "ear" curve
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + topRadius, y: rect.minY + topRadius),
            control: CGPoint(x: rect.minX + topRadius, y: rect.minY)
        )

        // Left edge
        path.addLine(to: CGPoint(
            x: rect.minX + topRadius,
            y: rect.maxY - bottomRadius
        ))

        // Bottom-left convex rounded corner
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + topRadius + bottomRadius, y: rect.maxY),
            control: CGPoint(x: rect.minX + topRadius, y: rect.maxY)
        )

        // Bottom edge
        path.addLine(to: CGPoint(
            x: rect.maxX - topRadius - bottomRadius,
            y: rect.maxY
        ))

        // Bottom-right convex rounded corner
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - topRadius, y: rect.maxY - bottomRadius),
            control: CGPoint(x: rect.maxX - topRadius, y: rect.maxY)
        )

        // Right edge
        path.addLine(to: CGPoint(
            x: rect.maxX - topRadius,
            y: rect.minY + topRadius
        ))

        // Top-right concave "ear" curve
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control: CGPoint(x: rect.maxX - topRadius, y: rect.minY)
        )

        path.closeSubpath()
        return path
    }
}
