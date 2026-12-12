import AppKit
import SwiftUI

public struct MenuBarStatusView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable private var viewModel: DashboardViewModel
    @Bindable private var widgetSettings: WidgetSettingsStore
    private let onOpenSettings: () -> Void

    public init(
        viewModel: DashboardViewModel,
        widgetSettings: WidgetSettingsStore,
        onOpenSettings: @escaping () -> Void = {}
    ) {
        self.viewModel = viewModel
        self.widgetSettings = widgetSettings
        self.onOpenSettings = onOpenSettings
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
            HStack {
                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ThemeColors.brandGradient)

                Text("MacPulse")
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textPrimary)

                Spacer()

                Text(viewModel.isMonitoring ? "LIVE" : "PAUZA")
                    .font(ThemeTypography.micro)
                    .foregroundStyle(
                        viewModel.isMonitoring ? ThemeColors.statusOptimal : ThemeColors.textTertiary
                    )
            }

            Divider()
                .overlay(ThemeColors.borderSubtle)

            metricLine(
                icon: "cpu",
                title: "CPU",
                value: ByteFormatter.formatPercent(snapshot.cpu.totalUsagePercent),
                progress: snapshot.cpu.totalUsagePercent / 100.0
            )

            metricLine(
                icon: "memorychip",
                title: "RAM",
                value: "\(ByteFormatter.formatBytes(snapshot.memory.usedBytes)) / \(ByteFormatter.formatBytes(snapshot.memory.totalBytes))",
                progress: snapshot.memory.usagePercent / 100.0
            )

            metricLine(
                icon: "internaldrive",
                title: "Dysk",
                value: "R \(ByteFormatter.formatRate(snapshot.disk.readBytesPerSecond)) • W \(ByteFormatter.formatRate(snapshot.disk.writeBytesPerSecond))",
                progress: snapshot.disk.usagePercent / 100.0
            )

            HStack {
                Label("Sieć", systemImage: "network")
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                Spacer()
                Text("↓ \(ByteFormatter.formatRate(snapshot.network.downloadBytesPerSecond))  ↑ \(ByteFormatter.formatRate(snapshot.network.uploadBytesPerSecond))")
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
            }

            Divider()
                .overlay(ThemeColors.borderSubtle)

            VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                Text("WIDGETY NA PULPICIE")
                    .font(ThemeTypography.micro)
                    .tracking(0.5)
                    .foregroundStyle(ThemeColors.textTertiary)

                HStack(spacing: ThemeSpacing.xs) {
                    ForEach(WidgetMetricKind.allCases) { kind in
                        desktopQuickToggle(for: kind)
                    }
                }
            }

            Divider()
                .overlay(ThemeColors.borderSubtle)

            HStack(spacing: ThemeSpacing.xs) {
                Button {
                    activateMainWindow()
                } label: {
                    Text("Otwórz")
                }
                .buttonStyle(GamingButtonStyle(variant: .primary, fullWidth: true))

                Button {
                    activateMainWindow()
                    onOpenSettings()
                } label: {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(GamingButtonStyle(variant: .secondary))
                .help("Ustawienia (⌘,)")
                .accessibilityLabel("Ustawienia")

                Button {
                    NSApp.terminate(nil)
                } label: {
                    Text("Zakończ")
                }
                .buttonStyle(GamingButtonStyle(variant: .secondary))
            }
        }
        .padding(ThemeSpacing.md)
        .frame(width: 332)
        .background(ThemeColors.bgCanvas)
        .preferredColorScheme(.dark)
        .task {
            viewModel.startMonitoring()
        }
    }

    private func desktopQuickToggle(for kind: WidgetMetricKind) -> some View {
        let isEnabled = widgetSettings.isDesktopWidgetEnabled(kind)

        return Button {
            if reduceMotion {
                widgetSettings.toggleDesktopWidget(kind)
            } else {
                withAnimation(.easeOut(duration: 0.15)) {
                    widgetSettings.toggleDesktopWidget(kind)
                }
            }
        } label: {
            VStack(spacing: ThemeSpacing.xxs) {
                Image(systemName: kind.systemImage)
                    .font(.system(size: 11, weight: .semibold))
                Text(kind.title)
                    .font(ThemeTypography.micro)
            }
            .foregroundStyle(isEnabled ? ThemeColors.textPrimary : ThemeColors.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, ThemeSpacing.xs)
        }
        .buttonStyle(
            SelectableCardButtonStyle(
                isSelected: isEnabled,
                cornerRadius: ThemeSpacing.rowCornerRadius,
                unselectedBackground: ThemeColors.bgElevated
            )
        )
        .help(isEnabled ? "Ukryj widget \(kind.title) na pulpicie" : "Pokaż widget \(kind.title) na pulpicie")
    }

    private func activateMainWindow() {
        NSApp.activate()
        if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
            window.makeKeyAndOrderFront(nil)
        }
    }

    private var snapshot: SystemSnapshot {
        viewModel.latestSnapshot ?? SystemSnapshot(
            cpu: .zero,
            memory: .zero,
            disk: .zero,
            network: .zero
        )
    }

    private func metricLine(
        icon: String,
        title: String,
        value: String,
        progress: Double
    ) -> some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
            HStack {
                Label(title, systemImage: icon)
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                Spacer()
                Text(value)
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
            }
            GradientProgressBar(progress: progress, height: 4)
        }
    }
}
