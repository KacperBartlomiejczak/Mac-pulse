import SwiftUI

public struct GradientProgressBar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let progress: Double
    private let height: CGFloat

    public init(progress: Double, height: CGFloat = 8) {
        self.progress = min(max(progress, 0), 1)
        self.height = height
    }

    public var body: some View {
        GeometryReader { proxy in
            let fillWidth = max(proxy.size.width * progress, progress > 0 ? height : 0)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(ThemeColors.borderSubtle)

                Capsule()
                    .fill(ThemeColors.brandHorizontalGradient)
                    .frame(width: fillWidth)
                    .shadow(
                        color: ThemeColors.accentBlue.opacity(0.3),
                        radius: 6,
                        x: 0,
                        y: 0
                    )
                    .animation(
                        reduceMotion ? nil : .easeOut(duration: 0.25),
                        value: progress
                    )
            }
        }
        .frame(height: height)
        .accessibilityValue("\(Int((progress * 100).rounded()))%")
    }
}
