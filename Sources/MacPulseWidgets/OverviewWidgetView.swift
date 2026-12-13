import MacPulseCore
import SwiftUI
import WidgetKit

struct OverviewWidgetView: View {
    let entry: MacPulseWidgetEntry

    var body: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
            HStack(spacing: ThemeSpacing.xs) {
                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(ThemeColors.brandGradient)

                Text("MACPULSE")
                    .font(ThemeTypography.cardHeader)
                    .tracking(0.5)
                    .foregroundStyle(ThemeColors.textSecondary)

                Spacer()

                Text("ZASOBY SYSTEMU")
                    .font(ThemeTypography.micro)
                    .tracking(0.5)
                    .foregroundStyle(ThemeColors.textTertiary)
            }

            HStack(spacing: ThemeSpacing.sm) {
                metricTile(
                    kind: .cpu,
                    progress: entry.snapshot.cpu.totalUsagePercent / 100.0,
                    primary: "\(Int(entry.snapshot.cpu.totalUsagePercent.rounded()))%",
                    detail: "\(entry.snapshot.cpu.coreCount) rdz."
                )

                metricTile(
                    kind: .memory,
                    progress: entry.snapshot.memory.usagePercent / 100.0,
                    primary: "\(Int(entry.snapshot.memory.usagePercent.rounded()))%",
                    detail: ByteFormatter.formatBytes(entry.snapshot.memory.usedBytes)
                )

                metricTile(
                    kind: .disk,
                    progress: entry.snapshot.disk.usagePercent / 100.0,
                    primary: "\(Int(entry.snapshot.disk.usagePercent.rounded()))%",
                    detail: ByteFormatter.formatBytes(entry.snapshot.disk.freeBytes)
                )

                networkTile
            }
        }
        .preferredColorScheme(.dark)
        .containerBackground(for: .widget) {
            ZStack {
                ThemeColors.bgCanvas
                RadialGradient(
                    colors: [
                        ThemeColors.accentPurple.opacity(0.16),
                        ThemeColors.accentBlue.opacity(0.06),
                        .clear
                    ],
                    center: .topLeading,
                    startRadius: 8,
                    endRadius: 260
                )
            }
        }
    }

    private func metricTile(
        kind: WidgetMetricKind,
        progress: Double,
        primary: String,
        detail: String
    ) -> some View {
        VStack(spacing: ThemeSpacing.xs) {
            CircularMetricGauge(
                progress: progress,
                lineWidth: 4,
                centerText: primary
            )
            .frame(width: 56, height: 56)

            VStack(spacing: ThemeSpacing.xxs) {
                Text(kind.title)
                    .font(ThemeTypography.micro)
                    .foregroundStyle(ThemeColors.textPrimary)
                Text(detail)
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var networkTile: some View {
        VStack(spacing: ThemeSpacing.xs) {
            ZStack {
                Circle()
                    .fill(ThemeColors.bgElevated)
                    .overlay(Circle().strokeBorder(ThemeColors.borderAccent, lineWidth: 1))
                    .frame(width: 56, height: 56)

                VStack(spacing: ThemeSpacing.xxs) {
                    Image(systemName: "network")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ThemeColors.brandGradient)
                    Text(ByteFormatter.formatRate(entry.snapshot.network.downloadBytesPerSecond))
                        .font(.system(size: 9, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .padding(.horizontal, ThemeSpacing.xxs)
                }
            }

            VStack(spacing: ThemeSpacing.xxs) {
                Text("Sieć")
                    .font(ThemeTypography.micro)
                    .foregroundStyle(ThemeColors.textPrimary)
                Text("↑ \(ByteFormatter.formatRate(entry.snapshot.network.uploadBytesPerSecond))")
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .frame(maxWidth: .infinity)
    }
}
