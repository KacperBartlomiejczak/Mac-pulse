import SwiftUI

public struct MetricDetailItem: Identifiable, Sendable, Equatable {
    public let id: String
    public let label: String
    public let value: String

    public init(label: String, value: String) {
        self.id = label
        self.label = label
        self.value = value
    }
}

public struct MetricCardView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    private let title: String
    private let systemImage: String
    private let primaryValue: String
    private let subtitle: String
    private let loadLevel: ResourceLoadLevel?
    private let progress: Double?
    private let sparklineValues: [Double]
    private let sparklineDomain: ClosedRange<Double>
    private let details: [MetricDetailItem]

    public init(
        title: String,
        systemImage: String,
        primaryValue: String,
        subtitle: String,
        loadLevel: ResourceLoadLevel? = nil,
        progress: Double? = nil,
        sparklineValues: [Double],
        sparklineDomain: ClosedRange<Double> = 0...100,
        details: [MetricDetailItem]
    ) {
        self.title = title
        self.systemImage = systemImage
        self.primaryValue = primaryValue
        self.subtitle = subtitle
        self.loadLevel = loadLevel
        self.progress = progress
        self.sparklineValues = sparklineValues
        self.sparklineDomain = sparklineDomain
        self.details = details
    }

    public var body: some View {
        GlassCard(isHighlighted: isHovered || loadLevel == .critical) {
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                headerRow

                HStack(alignment: .firstTextBaseline, spacing: ThemeSpacing.xs) {
                    Text(primaryValue)
                        .font(ThemeTypography.kpiValue)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)

                    Spacer(minLength: ThemeSpacing.xs)

                    Text(subtitle)
                        .font(ThemeTypography.caption)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textSecondary)
                        .lineLimit(1)
                }

                if let progress {
                    GradientProgressBar(progress: progress)
                }

                MetricSparklineChart(
                    values: sparklineValues.isEmpty ? [0, 0] : sparklineValues,
                    yDomain: sparklineDomain
                )
                .frame(height: 56)

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                HStack(spacing: ThemeSpacing.md) {
                    ForEach(details) { item in
                        VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                            Text(item.label)
                                .font(ThemeTypography.micro)
                                .foregroundStyle(ThemeColors.textSecondary)
                            Text(item.value)
                                .font(ThemeTypography.rowPrimary)
                                .monospacedDigit()
                                .foregroundStyle(ThemeColors.textPrimary)
                        }
                        if item.id != details.last?.id {
                            Spacer(minLength: ThemeSpacing.xs)
                        }
                    }
                }
            }
        }
        .onHover { hovering in
            if reduceMotion {
                isHovered = hovering
            } else {
                withAnimation(.easeOut(duration: 0.16)) {
                    isHovered = hovering
                }
            }
        }
    }

    private var headerRow: some View {
        HStack(spacing: ThemeSpacing.xs) {
            Image(systemName: systemImage)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(ThemeColors.brandGradient)
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                        .fill(ThemeColors.accentPurple.opacity(0.14))
                )

            Text(title.uppercased())
                .font(ThemeTypography.cardHeader)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)

            Spacer()

            if let loadLevel {
                HStack(spacing: ThemeSpacing.xxs) {
                    Circle()
                        .fill(loadLevel.color)
                        .frame(width: 8, height: 8)
                    Text(loadLevel.label)
                        .font(ThemeTypography.micro)
                        .foregroundStyle(loadLevel.color)
                }
                .padding(.horizontal, ThemeSpacing.xs)
                .padding(.vertical, ThemeSpacing.xxs)
                .background(
                    Capsule()
                        .fill(loadLevel.color.opacity(0.14))
                )
            }
        }
    }
}
