import SwiftUI

public struct NotchExpandedView: View {
    let viewModel: NotchViewModel

    public init(viewModel: NotchViewModel) {
        self.viewModel = viewModel
    }

    private var brandGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: 0x8B5CF6), Color(hex: 0x6366F1), Color(hex: 0x3B82F6)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // 14 pt NotchShape topCornerRadius inset + 12 pt inner visual margin on hardware notch;
    // standard 16 pt margin on floating capsule without ears.
    private var horizontalInset: CGFloat {
        viewModel.geometry.isFloatingCapsule ? ThemeSpacing.md : 26
    }

    public var body: some View {
        VStack(spacing: ThemeSpacing.xs) {
            headerRow

            if let primaryAlert = viewModel.primaryAlert {
                NotchAlertBannerView(
                    alert: primaryAlert,
                    additionalCount: max(0, viewModel.activeAlerts.count - 1),
                    isCompact: false
                ) {
                    viewModel.dismissAlert(primaryAlert)
                }
                .padding(.horizontal, horizontalInset)
            }

            Grid(horizontalSpacing: ThemeSpacing.xs, verticalSpacing: ThemeSpacing.xs) {
                GridRow {
                    NotchMetricTile(
                        title: "CPU",
                        systemImage: "cpu",
                        primaryValue: ByteFormatter.formatPercent(viewModel.snapshot.cpu.totalUsagePercent, decimals: 0),
                        subtitle: "U \(ByteFormatter.formatPercent(viewModel.snapshot.cpu.userPercent, decimals: 0)) · S \(ByteFormatter.formatPercent(viewModel.snapshot.cpu.systemPercent, decimals: 0))",
                        progress: viewModel.snapshot.cpu.totalUsagePercent / 100.0,
                        loadLevel: viewModel.cpuLoadLevel
                    )

                    NotchMetricTile(
                        title: "RAM",
                        systemImage: "memorychip",
                        primaryValue: ByteFormatter.formatPercent(viewModel.snapshot.memory.usagePercent, decimals: 0),
                        subtitle: "\(ByteFormatter.formatBytes(viewModel.snapshot.memory.usedBytes)) / \(ByteFormatter.formatBytes(viewModel.snapshot.memory.totalBytes))",
                        progress: viewModel.snapshot.memory.usagePercent / 100.0,
                        loadLevel: viewModel.memoryLoadLevel
                    )
                }

                GridRow {
                    NotchMetricTile(
                        title: L10n.text("DYSK", en: "DISK"),
                        systemImage: "internaldrive",
                        primaryValue: ByteFormatter.formatPercent(viewModel.snapshot.disk.usagePercent, decimals: 0),
                        subtitle: "\(ByteFormatter.formatBytes(viewModel.snapshot.disk.freeBytes)) \(L10n.text("wolne", en: "free"))",
                        progress: viewModel.snapshot.disk.usagePercent / 100.0,
                        loadLevel: viewModel.diskLoadLevel
                    )

                    networkTile
                }
            }
            .padding(.horizontal, horizontalInset)
            .padding(.bottom, ThemeSpacing.md)
        }
    }

    private var headerRow: some View {
        HStack(spacing: ThemeSpacing.xs) {
            HStack(spacing: ThemeSpacing.xxs) {
                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(brandGradient)

                Text("MacPulse")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xF8FAFC))
            }
            .padding(.leading, horizontalInset)

            Spacer()

            HStack(spacing: ThemeSpacing.xxs) {
                Button(action: viewModel.openMainWindow) {
                    Image(systemName: "macwindow")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x94A3B8))
                        .frame(width: 24, height: 24)
                        .clipShape(.rect(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous))
                }
                .buttonStyle(NotchIconButtonStyle())
                .accessibilityLabel(L10n.text("Otwórz okno MacPulse", en: "Open MacPulse window"))

                Button(action: viewModel.togglePinnedExpanded) {
                    Image(systemName: viewModel.isPinnedExpanded ? "pin.fill" : "pin")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(viewModel.isPinnedExpanded ? Color(hex: 0x8B5CF6) : Color(hex: 0x94A3B8))
                        .frame(width: 24, height: 24)
                        .background(viewModel.isPinnedExpanded ? Color(hex: 0x1A2035) : Color.clear)
                        .clipShape(.rect(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous))
                }
                .buttonStyle(NotchIconButtonStyle())
                .accessibilityLabel(
                    viewModel.isPinnedExpanded
                        ? L10n.text("Odepnij panel", en: "Unpin panel")
                        : L10n.text("Przypnij panel", en: "Pin panel")
                )

                Button(action: viewModel.collapse) {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x94A3B8))
                        .frame(width: 24, height: 24)
                        .clipShape(.rect(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous))
                }
                .buttonStyle(NotchIconButtonStyle())
                .accessibilityLabel(L10n.text("Zwiń panel", en: "Collapse panel"))
            }
            .padding(.trailing, horizontalInset)
        }
        .frame(height: viewModel.geometry.topHeaderHeight)
    }

    private var networkTile: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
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

                    Text(ByteFormatter.formatRate(viewModel.snapshot.network.downloadBytesPerSecond))
                        .font(.system(size: 13, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Color(hex: 0xF8FAFC))
                }

                HStack(spacing: ThemeSpacing.xxs) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(hex: 0x8B5CF6))

                    Text(ByteFormatter.formatRate(viewModel.snapshot.network.uploadBytesPerSecond))
                        .font(.system(size: 12, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(Color(hex: 0x94A3B8))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(ThemeSpacing.sm)
        .background(Color(hex: 0x121624))
        .clipShape(.rect(cornerRadius: ThemeSpacing.cardCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ThemeSpacing.cardCornerRadius, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            L10n.text(
                "Sieć: pobieranie \(ByteFormatter.formatRate(viewModel.snapshot.network.downloadBytesPerSecond)), wysyłanie \(ByteFormatter.formatRate(viewModel.snapshot.network.uploadBytesPerSecond))",
                en: "Network: download \(ByteFormatter.formatRate(viewModel.snapshot.network.downloadBytesPerSecond)), upload \(ByteFormatter.formatRate(viewModel.snapshot.network.uploadBytesPerSecond))"
            )
        )
    }
}
