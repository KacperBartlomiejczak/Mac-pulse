import MacPulseCore
import SwiftUI
import WidgetKit

struct SingleMetricWidgetView: View {
    @Environment(\.widgetFamily) private var family

    let kind: WidgetMetricKind
    let entry: MacPulseWidgetEntry

    var body: some View {
        Group {
            switch family {
            case .systemMedium:
                mediumLayout
            default:
                smallLayout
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
                    endRadius: 200
                )
            }
        }
    }

    private var smallLayout: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
            headerRow

            if kind == .network {
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                    Text("↓ \(ByteFormatter.formatRate(entry.snapshot.network.downloadBytesPerSecond))")
                        .font(.system(size: 20, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    Text("↑ \(ByteFormatter.formatRate(entry.snapshot.network.uploadBytesPerSecond))")
                        .font(.system(size: 14, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.accentCyan)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Spacer(minLength: 0)
            } else {
                Spacer(minLength: 0)
                HStack {
                    Spacer(minLength: 0)
                    CircularMetricGauge(
                        progress: progressFraction,
                        lineWidth: 8,
                        centerText: primaryCenterText,
                        subtitleText: secondaryCenterText
                    )
                    .frame(width: 84, height: 84)
                    Spacer(minLength: 0)
                }
                Spacer(minLength: 0)
            }

            HStack {
                Text(smallFooterLeading)
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: ThemeSpacing.xxs)
                Text(smallFooterTrailing)
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textTertiary)
                    .lineLimit(1)
            }
        }
    }

    private var mediumLayout: some View {
        HStack(spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                headerRow
                Spacer(minLength: 0)

                if kind == .network {
                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                        Text("↓ \(ByteFormatter.formatRate(entry.snapshot.network.downloadBytesPerSecond))")
                            .font(.system(size: 22, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(ThemeColors.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)

                        Text("↑ \(ByteFormatter.formatRate(entry.snapshot.network.uploadBytesPerSecond))")
                            .font(.system(size: 14, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(ThemeColors.accentCyan)
                            .lineLimit(1)
                    }
                } else {
                    CircularMetricGauge(
                        progress: progressFraction,
                        lineWidth: 8,
                        centerText: primaryCenterText,
                        subtitleText: secondaryCenterText
                    )
                    .frame(width: 88, height: 88)
                }

                Spacer(minLength: 0)
            }
            .frame(width: 116, alignment: .leading)

            Rectangle()
                .fill(ThemeColors.borderSubtle)
                .frame(width: 1)
                .padding(.vertical, ThemeSpacing.xxs)

            VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                ForEach(detailRows, id: \.label) { row in
                    HStack {
                        Text(row.label)
                            .font(ThemeTypography.caption)
                            .foregroundStyle(ThemeColors.textSecondary)
                        Spacer(minLength: ThemeSpacing.xs)
                        Text(row.value)
                            .font(ThemeTypography.rowPrimary)
                            .monospacedDigit()
                            .foregroundStyle(ThemeColors.textPrimary)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 0)

                GradientProgressBar(progress: progressFraction, height: 4)
            }
        }
    }

    private var headerRow: some View {
        HStack(spacing: ThemeSpacing.xs) {
            Image(systemName: kind.systemImage)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(ThemeColors.brandGradient)

            Text(kind.title.uppercased())
                .font(ThemeTypography.cardHeader)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)

            Spacer(minLength: ThemeSpacing.xxs)

            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)
        }
    }

    private var progressFraction: Double {
        switch kind {
        case .cpu:
            return entry.snapshot.cpu.totalUsagePercent / 100.0
        case .memory:
            return entry.snapshot.memory.usagePercent / 100.0
        case .disk:
            return entry.snapshot.disk.usagePercent / 100.0
        case .network:
            let mbPerSec = entry.snapshot.network.totalThroughputBytesPerSecond / 1_048_576.0
            return min(mbPerSec / 50.0, 1.0)
        }
    }

    private var primaryCenterText: String {
        switch kind {
        case .cpu:
            return "\(Int(entry.snapshot.cpu.totalUsagePercent.rounded()))%"
        case .memory:
            return "\(Int(entry.snapshot.memory.usagePercent.rounded()))%"
        case .disk:
            return "\(Int(entry.snapshot.disk.usagePercent.rounded()))%"
        case .network:
            return ByteFormatter.formatRate(entry.snapshot.network.downloadBytesPerSecond)
        }
    }

    private var secondaryCenterText: String? {
        switch kind {
        case .cpu:
            return "\(entry.snapshot.cpu.coreCount) rdz."
        case .memory:
            return ByteFormatter.formatBytes(entry.snapshot.memory.usedBytes)
        case .disk:
            return ByteFormatter.formatBytes(entry.snapshot.disk.usedBytes)
        case .network:
            return nil
        }
    }

    private var smallFooterLeading: String {
        switch kind {
        case .cpu:
            return "U \(Int(entry.snapshot.cpu.userPercent.rounded()))%"
        case .memory:
            return ByteFormatter.formatBytes(entry.snapshot.memory.usedBytes)
        case .disk:
            return ByteFormatter.formatBytes(entry.snapshot.disk.freeBytes)
        case .network:
            return "↓ \(ByteFormatter.formatBytes(entry.snapshot.network.totalReceivedBytes))"
        }
    }

    private var smallFooterTrailing: String {
        switch kind {
        case .cpu:
            return "S \(Int(entry.snapshot.cpu.systemPercent.rounded()))%"
        case .memory:
            return "/ \(ByteFormatter.formatBytes(entry.snapshot.memory.totalBytes))"
        case .disk:
            return "wolne"
        case .network:
            return "↑ \(ByteFormatter.formatBytes(entry.snapshot.network.totalSentBytes))"
        }
    }

    private var detailRows: [(label: String, value: String)] {
        switch kind {
        case .cpu:
            return [
                ("Użytkownik", ByteFormatter.formatPercent(entry.snapshot.cpu.userPercent, decimals: 1)),
                ("System", ByteFormatter.formatPercent(entry.snapshot.cpu.systemPercent, decimals: 1)),
                ("Bezczynność", ByteFormatter.formatPercent(entry.snapshot.cpu.idlePercent, decimals: 1))
            ]
        case .memory:
            return [
                ("Używane", ByteFormatter.formatBytes(entry.snapshot.memory.usedBytes)),
                ("Łącznie", ByteFormatter.formatBytes(entry.snapshot.memory.totalBytes)),
                ("Skompresowane", ByteFormatter.formatBytes(entry.snapshot.memory.compressedBytes))
            ]
        case .disk:
            return [
                ("Zajęte", ByteFormatter.formatBytes(entry.snapshot.disk.usedBytes)),
                ("Wolne", ByteFormatter.formatBytes(entry.snapshot.disk.freeBytes)),
                ("I/O", "R \(ByteFormatter.formatRate(entry.snapshot.disk.readBytesPerSecond))")
            ]
        case .network:
            return [
                ("Pobieranie", ByteFormatter.formatRate(entry.snapshot.network.downloadBytesPerSecond)),
                ("Wysyłanie", ByteFormatter.formatRate(entry.snapshot.network.uploadBytesPerSecond)),
                ("Pobrano", ByteFormatter.formatBytes(entry.snapshot.network.totalReceivedBytes))
            ]
        }
    }

    private var statusColor: Color {
        let level: ResourceLoadLevel
        switch kind {
        case .cpu:
            level = entry.snapshot.cpu.loadLevel
        case .memory:
            level = entry.snapshot.memory.loadLevel
        case .disk:
            level = entry.snapshot.disk.loadLevel
        case .network:
            let mbPerSec = entry.snapshot.network.totalThroughputBytesPerSecond / 1_048_576.0
            level = mbPerSec >= 50 ? .critical : (mbPerSec >= 10 ? .elevated : .optimal)
        }

        switch level {
        case .optimal:
            return ThemeColors.statusOptimal
        case .elevated:
            return ThemeColors.statusElevated
        case .critical:
            return ThemeColors.statusCritical
        }
    }
}
