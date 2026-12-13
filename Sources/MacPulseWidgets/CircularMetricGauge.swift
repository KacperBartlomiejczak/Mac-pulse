import MacPulseCore
import SwiftUI

struct CircularMetricGauge: View {
    let progress: Double
    let lineWidth: CGFloat
    let centerText: String
    let subtitleText: String?

    init(
        progress: Double,
        lineWidth: CGFloat = 8,
        centerText: String,
        subtitleText: String? = nil
    ) {
        self.progress = min(max(progress, 0), 1)
        self.lineWidth = lineWidth
        self.centerText = centerText
        self.subtitleText = subtitleText
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(ThemeColors.bgSurfaceHover, lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: max(progress, 0.02))
                .stroke(
                    ThemeColors.brandGradient,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: ThemeColors.brandGlowColor.opacity(0.30), radius: 8, x: 0, y: 0)

            VStack(spacing: 0) {
                Text(centerText)
                    .font(.system(size: subtitleText == nil ? 16 : 18, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                if let subtitleText {
                    Text(subtitleText)
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            .padding(.horizontal, ThemeSpacing.xs)
        }
    }
}
