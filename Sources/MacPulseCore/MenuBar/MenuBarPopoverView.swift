import SwiftUI

public struct MenuBarPopoverView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let dashboardViewModel: DashboardViewModel
    let onOpenMainWindow: () -> Void
    let onOpenSettings: () -> Void
    let onQuit: () -> Void

    public init(
        dashboardViewModel: DashboardViewModel,
        onOpenMainWindow: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.dashboardViewModel = dashboardViewModel
        self.onOpenMainWindow = onOpenMainWindow
        self.onOpenSettings = onOpenSettings
        self.onQuit = onQuit
    }

    private var snapshot: SystemSnapshot {
        dashboardViewModel.latestSnapshot ?? SystemSnapshot(
            cpu: .zero,
            memory: .zero,
            disk: .zero,
            network: .zero
        )
    }

    private var brandGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: 0x8B5CF6), Color(hex: 0x6366F1), Color(hex: 0x3B82F6)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
            headerSection

            Grid(horizontalSpacing: ThemeSpacing.xs, verticalSpacing: ThemeSpacing.xs) {
                GridRow {
                    metricCard(
                        title: "CPU",
                        systemImage: "cpu",
                        value: ByteFormatter.formatPercent(snapshot.cpu.totalUsagePercent, decimals: 0),
                        subtitle: "U \(ByteFormatter.formatPercent(snapshot.cpu.userPercent, decimals: 0)) · S \(ByteFormatter.formatPercent(snapshot.cpu.systemPercent, decimals: 0))",
                        loadLevel: snapshot.cpu.loadLevel,
                        sparklineValues: dashboardViewModel.cpuHistory,
                        yDomain: 0...100
                    )

                    metricCard(
                        title: "RAM",
                        systemImage: "memorychip",
                        value: ByteFormatter.formatPercent(snapshot.memory.usagePercent, decimals: 0),
                        subtitle: "\(ByteFormatter.formatBytes(snapshot.memory.usedBytes)) / \(ByteFormatter.formatBytes(snapshot.memory.totalBytes))",
                        loadLevel: snapshot.memory.loadLevel,
                        sparklineValues: dashboardViewModel.memoryHistory,
                        yDomain: 0...100
                    )
                }

                GridRow {
                    metricCard(
                        title: L10n.text("DYSK", en: "DISK"),
                        systemImage: "internaldrive",
                        value: ByteFormatter.formatPercent(snapshot.disk.usagePercent, decimals: 0),
                        subtitle: "\(ByteFormatter.formatBytes(snapshot.disk.freeBytes)) \(L10n.text("wolne", en: "free"))",
                        loadLevel: snapshot.disk.loadLevel,
                        sparklineValues: dashboardViewModel.diskThroughputHistoryMB,
                        yDomain: 0...max(dashboardViewModel.diskThroughputHistoryMB.max() ?? 10, 10)
                    )

                    networkCard
                }
            }

            hardwareStrip

            Divider()
                .overlay(Color.white.opacity(0.08))

            footerActions
        }
        .padding(ThemeSpacing.md)
        .frame(width: 368)
        .background(Color(hex: 0x0B0D14))
        .preferredColorScheme(.dark)
    }

    private var headerSection: some View {
        HStack(spacing: ThemeSpacing.xs) {
            HStack(spacing: ThemeSpacing.xs) {
                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(brandGradient)

                Text("MacPulse")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xF8FAFC))

                Circle()
                    .fill(dashboardViewModel.isMonitoring ? Color(hex: 0x34D399) : Color(hex: 0x64748B))
                    .frame(width: 6, height: 6)
                    .accessibilityHidden(true)
            }

            Spacer()

            Text(L10n.text("Na żywo", en: "Live"))
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Color(hex: 0x94A3B8))
                .padding(.horizontal, ThemeSpacing.xs)
                .padding(.vertical, ThemeSpacing.xxs)
                .background(Color(hex: 0x121624), in: Capsule())
                .overlay {
                    Capsule()
                        .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                }
        }
    }

    private func metricCard(
        title: String,
        systemImage: String,
        value: String,
        subtitle: String,
        loadLevel: ResourceLoadLevel,
        sparklineValues: [Double],
        yDomain: ClosedRange<Double>
    ) -> some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
            HStack(spacing: ThemeSpacing.xxs) {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(brandGradient)

                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.5)
                    .foregroundStyle(Color(hex: 0x94A3B8))

                Spacer(minLength: 0)

                Circle()
                    .fill(statusColor(for: loadLevel))
                    .frame(width: 6, height: 6)
                    .accessibilityHidden(true)
            }

            Text(value)
                .font(.system(size: 20, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(Color(hex: 0xF8FAFC))
                .lineLimit(1)

            MetricSparklineChart(
                values: sparklineValues.isEmpty ? [0, 0] : sparklineValues,
                yDomain: yDomain,
                forceDarkBrandStyle: true
            )
            .frame(height: 24)

            Text(subtitle)
                .font(.system(size: 11, weight: .regular))
                .monospacedDigit()
                .foregroundStyle(Color(hex: 0x94A3B8))
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .padding(ThemeSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: 0x121624))
        .clipShape(.rect(cornerRadius: ThemeSpacing.cardCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ThemeSpacing.cardCornerRadius, style: .continuous)
                .strokeBorder(
                    loadLevel == .critical ? Color(hex: 0xF43F5E).opacity(0.35) : Color.white.opacity(0.08),
                    lineWidth: 1
                )
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(value), \(subtitle)")
    }

    private var networkCard: some View {
        let maxNet = max(dashboardViewModel.networkThroughputHistoryMB.max() ?? 1, 1)

        return VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
            HStack(spacing: ThemeSpacing.xxs) {
                Image(systemName: "network")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(brandGradient)

                Text(L10n.text("SIEĆ", en: "NETWORK"))
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.5)
                    .foregroundStyle(Color(hex: 0x94A3B8))

                Spacer(minLength: 0)

                Circle()
                    .fill(Color(hex: 0x22D3EE))
                    .frame(width: 6, height: 6)
                    .accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                HStack(spacing: ThemeSpacing.xxs) {
                    Image(systemName: "arrow.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(hex: 0x22D3EE))

                    Text(ByteFormatter.formatRate(snapshot.network.downloadBytesPerSecond))
                        .font(.system(size: 13, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color(hex: 0xF8FAFC))
                        .lineLimit(1)
                }

                HStack(spacing: ThemeSpacing.xxs) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(hex: 0x8B5CF6))

                    Text(ByteFormatter.formatRate(snapshot.network.uploadBytesPerSecond))
                        .font(.system(size: 11, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(Color(hex: 0x94A3B8))
                        .lineLimit(1)
                }
            }

            MetricSparklineChart(
                values: dashboardViewModel.networkThroughputHistoryMB.isEmpty
                    ? [0, 0]
                    : dashboardViewModel.networkThroughputHistoryMB,
                yDomain: 0...maxNet,
                forceDarkBrandStyle: true
            )
            .frame(height: 24)

            Text("\(L10n.text("Łącznie", en: "Total")) ↓ \(ByteFormatter.formatBytes(snapshot.network.totalReceivedBytes))")
                .font(.system(size: 11, weight: .regular))
                .monospacedDigit()
                .foregroundStyle(Color(hex: 0x94A3B8))
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .padding(ThemeSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: 0x121624))
        .clipShape(.rect(cornerRadius: ThemeSpacing.cardCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ThemeSpacing.cardCornerRadius, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            L10n.text(
                "Sieć: pobieranie \(ByteFormatter.formatRate(snapshot.network.downloadBytesPerSecond)), wysyłanie \(ByteFormatter.formatRate(snapshot.network.uploadBytesPerSecond))",
                en: "Network: download \(ByteFormatter.formatRate(snapshot.network.downloadBytesPerSecond)), upload \(ByteFormatter.formatRate(snapshot.network.uploadBytesPerSecond))"
            )
        )
    }

    private var hardwareStrip: some View {
        HStack(spacing: ThemeSpacing.sm) {
            if snapshot.battery.isPresent {
                HStack(spacing: ThemeSpacing.xxs) {
                    Image(systemName: snapshot.battery.isCharging ? "battery.100percent.bolt" : "battery.75percent")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(statusColor(for: snapshot.battery.loadLevel))

                    Text(ByteFormatter.formatPercent(snapshot.battery.chargePercent, decimals: 0))
                        .font(.system(size: 11, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color(hex: 0xF8FAFC))

                    if let watts = snapshot.battery.powerWatts {
                        Text(String(format: "%.1fW", abs(watts)))
                            .font(.system(size: 11, weight: .regular))
                            .monospacedDigit()
                            .foregroundStyle(Color(hex: 0x94A3B8))
                    }
                }
            }

            if !snapshot.gpu.deviceName.isEmpty {
                HStack(spacing: ThemeSpacing.xxs) {
                    Image(systemName: "gpu")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x8B5CF6))

                    Text("GPU \(ByteFormatter.formatPercent(snapshot.gpu.utilizationPercent, decimals: 0))")
                        .font(.system(size: 11, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color(hex: 0xF8FAFC))
                }
            }

            Spacer(minLength: 0)

            HStack(spacing: ThemeSpacing.xxs) {
                Circle()
                    .fill(statusColor(for: snapshot.thermal.state.loadLevel))
                    .frame(width: 6, height: 6)
                    .accessibilityHidden(true)

                Text(snapshot.thermal.state.title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color(hex: 0x94A3B8))
            }
        }
        .padding(.horizontal, ThemeSpacing.sm)
        .padding(.vertical, ThemeSpacing.xs)
        .background(Color(hex: 0x121624))
        .clipShape(.rect(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        }
    }

    private var footerActions: some View {
        HStack(spacing: ThemeSpacing.xs) {
            Button(action: onOpenMainWindow) {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: "macwindow")
                        .font(.system(size: 11, weight: .semibold))
                    Text(L10n.text("Otwórz MacPulse", en: "Open MacPulse"))
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(Color(hex: 0xF8FAFC))
                .frame(maxWidth: .infinity)
                .padding(.vertical, ThemeSpacing.xs)
                .background(brandGradient)
                .clipShape(.rect(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous))
            }
            .buttonStyle(PopoverActionButtonStyle(reduceMotion: reduceMotion))

            Button(action: onOpenSettings) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x94A3B8))
                    .frame(width: 32, height: 28)
                    .background(Color(hex: 0x121624))
                    .clipShape(.rect(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                    }
            }
            .buttonStyle(PopoverActionButtonStyle(reduceMotion: reduceMotion))
            .accessibilityLabel(L10n.text("Ustawienia", en: "Settings"))

            Button(action: onQuit) {
                Image(systemName: "power")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xF43F5E))
                    .frame(width: 32, height: 28)
                    .background(Color(hex: 0x121624))
                    .clipShape(.rect(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                    }
            }
            .buttonStyle(PopoverActionButtonStyle(reduceMotion: reduceMotion))
            .accessibilityLabel(L10n.text("Zakończ MacPulse", en: "Quit MacPulse"))
        }
    }

    private func statusColor(for level: ResourceLoadLevel) -> Color {
        switch level {
        case .optimal:
            Color(hex: 0x22D3EE)
        case .elevated:
            Color(hex: 0xF59E0B)
        case .critical:
            Color(hex: 0xF43F5E)
        }
    }
}

private struct PopoverActionButtonStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        PopoverActionButtonBody(
            configuration: configuration,
            reduceMotion: reduceMotion
        )
    }
}

private struct PopoverActionButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let reduceMotion: Bool
    @State private var isHovered = false

    var body: some View {
        configuration.label
            .overlay {
                if isHovered {
                    RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                        .fill(Color(hex: 0x1A2035).opacity(0.35))
                        .allowsHitTesting(false)
                }
            }
            .scaleEffect(reduceMotion ? 1.0 : (configuration.isPressed ? 0.97 : 1.0))
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: configuration.isPressed)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: isHovered)
            .onHover { hovering in
                isHovered = hovering
            }
    }
}
