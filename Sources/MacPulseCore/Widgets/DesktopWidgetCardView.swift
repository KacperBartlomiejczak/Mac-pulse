import SwiftUI

public struct DesktopWidgetCardView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    private let kind: WidgetMetricKind
    private let dashboardViewModel: DashboardViewModel
    private let settings: WidgetSettingsStore

    public init(
        kind: WidgetMetricKind,
        dashboardViewModel: DashboardViewModel,
        settings: WidgetSettingsStore
    ) {
        self.kind = kind
        self.dashboardViewModel = dashboardViewModel
        self.settings = settings
    }

    public var body: some View {
        let shape = RoundedRectangle(
            cornerRadius: ThemeSpacing.cardCornerRadius,
            style: .continuous
        )
        let loadLevel = currentLoadLevel
        let isHighlighted = isHovered || loadLevel == .critical

        VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
            headerRow(loadLevel: loadLevel)

            HStack(alignment: .firstTextBaseline, spacing: ThemeSpacing.xs) {
                Text(primaryValueText)
                    .font(.system(size: settings.widgetStyle == .compact ? 24 : 28, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Spacer(minLength: ThemeSpacing.xxs)

                if let badgeText = trailingBadgeText {
                    Text(badgeText)
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textSecondary)
                        .lineLimit(1)
                }
            }

            if settings.widgetStyle == .detailed {
                MetricSparklineChart(
                    values: sparklineValues,
                    yDomain: sparklineDomain
                )
                .frame(height: 36)
            }

            if let progress = progressValue {
                GradientProgressBar(progress: progress, height: 4)
            }

            Spacer(minLength: 0)

            footerRow
        }
        .padding(ThemeSpacing.md)
        .frame(
            width: settings.widgetStyle.panelSize.width,
            height: settings.widgetStyle.panelSize.height,
            alignment: .topLeading
        )
        .background {
            ZStack {
                shape.fill(.ultraThinMaterial)
                shape.fill(ThemeColors.bgElevated.opacity(0.65 * settings.widgetOpacity))
            }
        }
        .overlay {
            if isHighlighted {
                shape.strokeBorder(ThemeColors.brandGradient.opacity(0.55), lineWidth: 1)
            } else {
                shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
            }
        }
        .clipShape(shape)
        .shadow(
            color: isHighlighted ? ThemeColors.brandGlowColor.opacity(0.28) : Color.black.opacity(0.35),
            radius: isHighlighted ? 14 : 10,
            x: 0,
            y: 4
        )
        .preferredColorScheme(.dark)
        .onHover { hovering in
            if reduceMotion {
                isHovered = hovering
            } else {
                withAnimation(.easeOut(duration: 0.15)) {
                    isHovered = hovering
                }
            }
        }
    }

    private func headerRow(loadLevel: ResourceLoadLevel) -> some View {
        HStack(spacing: ThemeSpacing.xs) {
            Image(systemName: kind.systemImage)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(ThemeColors.brandGradient)

            Text(kind.title.uppercased())
                .font(ThemeTypography.cardHeader)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)

            Circle()
                .fill(statusColor(for: loadLevel))
                .frame(width: 8, height: 8)

            Spacer()

            if settings.isPositionLocked {
                Image(systemName: "lock.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(ThemeColors.textTertiary)
                    .help("Pozycja zablokowana")
            }

            if isHovered {
                Button {
                    settings.setDesktopWidget(kind, enabled: false)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ThemeColors.textSecondary)
                        .frame(width: 20, height: 20)
                        .background(
                            Circle()
                                .fill(ThemeColors.bgSurfaceHover)
                        )
                }
                .buttonStyle(.plain)
                .help("Ukryj widget \(kind.title)")
                .accessibilityLabel("Ukryj widget \(kind.title)")
            }
        }
    }

    private var footerRow: some View {
        HStack(spacing: ThemeSpacing.xs) {
            Text(footerLeadingText)
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textSecondary)
                .lineLimit(1)

            Spacer(minLength: ThemeSpacing.xxs)

            Text(footerTrailingText)
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textTertiary)
                .lineLimit(1)
        }
    }

    private var snapshot: SystemSnapshot {
        dashboardViewModel.latestSnapshot ?? SystemSnapshot(
            cpu: .zero,
            memory: .zero,
            disk: .zero,
            network: .zero
        )
    }

    private var currentLoadLevel: ResourceLoadLevel {
        switch kind {
        case .cpu:
            return ResourceLoadLevel.from(percentage: snapshot.cpu.totalUsagePercent)
        case .memory:
            return ResourceLoadLevel.from(percentage: snapshot.memory.usagePercent)
        case .disk:
            return ResourceLoadLevel.from(percentage: snapshot.disk.usagePercent)
        case .network:
            let mbPerSec = snapshot.network.totalThroughputBytesPerSecond / 1_048_576.0
            if mbPerSec >= 50 { return .critical }
            if mbPerSec >= 10 { return .elevated }
            return .optimal
        }
    }

    private var primaryValueText: String {
        switch kind {
        case .cpu:
            return ByteFormatter.formatPercent(snapshot.cpu.totalUsagePercent, decimals: 1)
        case .memory:
            return ByteFormatter.formatPercent(snapshot.memory.usagePercent, decimals: 1)
        case .disk:
            return ByteFormatter.formatPercent(snapshot.disk.usagePercent, decimals: 1)
        case .network:
            return "↓ \(ByteFormatter.formatRate(snapshot.network.downloadBytesPerSecond))"
        }
    }

    private var trailingBadgeText: String? {
        switch kind {
        case .cpu:
            return "\(snapshot.cpu.coreCount) rdzeni"
        case .memory:
            return ByteFormatter.formatBytes(snapshot.memory.usedBytes)
        case .disk:
            return ByteFormatter.formatBytes(snapshot.disk.freeBytes) + " wolne"
        case .network:
            return "↑ \(ByteFormatter.formatRate(snapshot.network.uploadBytesPerSecond))"
        }
    }

    private var progressValue: Double? {
        switch kind {
        case .cpu:
            return snapshot.cpu.totalUsagePercent / 100.0
        case .memory:
            return snapshot.memory.usagePercent / 100.0
        case .disk:
            return snapshot.disk.usagePercent / 100.0
        case .network:
            let mbPerSec = snapshot.network.totalThroughputBytesPerSecond / 1_048_576.0
            return min(mbPerSec / 50.0, 1.0)
        }
    }

    private var footerLeadingText: String {
        switch kind {
        case .cpu:
            return "User \(ByteFormatter.formatPercent(snapshot.cpu.userPercent, decimals: 0))"
        case .memory:
            return "\(ByteFormatter.formatBytes(snapshot.memory.usedBytes)) / \(ByteFormatter.formatBytes(snapshot.memory.totalBytes))"
        case .disk:
            return "R \(ByteFormatter.formatRate(snapshot.disk.readBytesPerSecond))"
        case .network:
            return "Łącznie ↓ \(ByteFormatter.formatBytes(snapshot.network.totalReceivedBytes))"
        }
    }

    private var footerTrailingText: String {
        switch kind {
        case .cpu:
            return "Sys \(ByteFormatter.formatPercent(snapshot.cpu.systemPercent, decimals: 0))"
        case .memory:
            return "Kompr. \(ByteFormatter.formatBytes(snapshot.memory.compressedBytes))"
        case .disk:
            return "W \(ByteFormatter.formatRate(snapshot.disk.writeBytesPerSecond))"
        case .network:
            return "↑ \(ByteFormatter.formatBytes(snapshot.network.totalSentBytes))"
        }
    }

    private var sparklineValues: [Double] {
        let values: [Double]
        switch kind {
        case .cpu:
            values = dashboardViewModel.cpuHistory
        case .memory:
            values = dashboardViewModel.memoryHistory
        case .disk:
            values = dashboardViewModel.diskThroughputHistoryMB
        case .network:
            values = dashboardViewModel.networkThroughputHistoryMB
        }
        return values.isEmpty ? [0, 0] : values
    }

    private var sparklineDomain: ClosedRange<Double> {
        switch kind {
        case .cpu, .memory:
            return 0...100
        case .disk, .network:
            let peak = sparklineValues.max() ?? 1.0
            return 0...max(peak * 1.2, 1.0)
        }
    }

    private func statusColor(for level: ResourceLoadLevel) -> Color {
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
