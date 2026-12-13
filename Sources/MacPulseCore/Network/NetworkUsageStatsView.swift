import AppKit
import SwiftUI

struct NetworkUsageStatsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable var viewModel: NetworkMonitorViewModel
    @State private var hoveredAppID: String?
    @State private var isResetAlertPresented = false

    private var summary: NetworkUsageSummary {
        viewModel.usageSummary
    }

    private var maxAppBytes: UInt64 {
        max(summary.apps.first?.totalBytes ?? 1, 1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
            kpiSummaryRow
            usageToolbar
            appsUsageTableCard
        }
        .alert(
            L10n.text("Wyzerować historię transferu?", en: "Reset Data Usage History?"),
            isPresented: $isResetAlertPresented
        ) {
            Button(L10n.text("Anuluj", en: "Cancel"), role: .cancel) {}
            Button(L10n.text("Wyzeruj", en: "Reset"), role: .destructive) {
                viewModel.resetUsageHistory()
            }
        } message: {
            Text(L10n.text(
                "Wszystkie zapisane statystyki dzienne i miesięczne zużycia transferu zostaną trwale usunięte.",
                en: "All recorded daily and monthly per-app transfer statistics will be permanently cleared."
            ))
        }
    }

    // MARK: - KPI Cards

    private var kpiSummaryRow: some View {
        HStack(spacing: ThemeSpacing.md) {
            kpiCard(
                header: L10n.text("ŁĄCZNY TRANSFER", en: "TOTAL TRANSFER"),
                value: ByteFormatter.formatBytes(summary.totalBytes),
                subtitle: periodSubtitle,
                systemImage: "arrow.up.arrow.down.circle.fill",
                accentColor: ThemeColors.accentPurple
            )

            kpiCard(
                header: L10n.text("POBRANO (↓)", en: "DOWNLOADED (↓)"),
                value: ByteFormatter.formatBytes(summary.totalBytesIn),
                subtitle: shareSubtitle(part: summary.totalBytesIn, total: summary.totalBytes),
                systemImage: "arrow.down.circle.fill",
                accentColor: ThemeColors.accentCyan
            )

            kpiCard(
                header: L10n.text("WYSŁANO (↑)", en: "UPLOADED (↑)"),
                value: ByteFormatter.formatBytes(summary.totalBytesOut),
                subtitle: shareSubtitle(part: summary.totalBytesOut, total: summary.totalBytes),
                systemImage: "arrow.up.circle.fill",
                accentColor: ThemeColors.accentBlue
            )

            kpiCard(
                header: L10n.text("LIDER ZUŻYCIA", en: "TOP CONSUMER"),
                value: summary.apps.first.map { ByteFormatter.formatBytes($0.totalBytes) } ?? "0 B",
                subtitle: summary.apps.first?.appName ?? L10n.text("Brak danych", en: "No data yet"),
                systemImage: "flame.fill",
                accentColor: ThemeColors.statusElevated
            )
        }
    }

    private func kpiCard(
        header: String,
        value: String,
        subtitle: String,
        systemImage: String,
        accentColor: Color
    ) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: systemImage)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(accentColor)
                        .accessibilityHidden(true)

                    Text(header)
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textSecondary)
                        .lineLimit(1)
                }

                Text(value)
                    .font(ThemeTypography.kpiValue)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(subtitle)
                    .font(ThemeTypography.caption)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    private var periodSubtitle: String {
        switch summary.period {
        case .today:
            return L10n.text(
                "\(summary.apps.count) aplikacji dzisiaj",
                en: "\(summary.apps.count) apps today"
            )
        case .thisMonth:
            let days = max(summary.activeDaysCount, 0)
            return L10n.text(
                "\(summary.apps.count) aplikacji · \(days) dni",
                en: "\(summary.apps.count) apps · \(days) days"
            )
        }
    }

    private func shareSubtitle(part: UInt64, total: UInt64) -> String {
        guard total > 0 else {
            return L10n.text("0% udziału", en: "0% share")
        }
        let pct = (Double(part) / Double(total)) * 100.0
        return L10n.text(
            "\(ByteFormatter.formatPercent(pct, decimals: 0)) całości",
            en: "\(ByteFormatter.formatPercent(pct, decimals: 0)) of total"
        )
    }

    // MARK: - Toolbar

    private var usageToolbar: some View {
        HStack(spacing: ThemeSpacing.md) {
            // Period switcher (Today / This Month)
            HStack(spacing: ThemeSpacing.xxs) {
                ForEach(NetworkUsagePeriod.allCases) { period in
                    let isSelected = viewModel.selectedUsagePeriod == period
                    Button {
                        applyMotion {
                            viewModel.selectedUsagePeriod = period
                        }
                    } label: {
                        Text(period.title)
                            .font(ThemeTypography.rowPrimary)
                            .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)
                            .padding(.horizontal, ThemeSpacing.sm)
                            .padding(.vertical, ThemeSpacing.xs)
                    }
                    .buttonStyle(
                        CompactInteractiveButtonStyle(
                            isSelected: isSelected,
                            showsIdleBackground: true,
                            cornerRadius: ThemeSpacing.rowCornerRadius
                        )
                    )
                }
            }
            .padding(ThemeSpacing.xxs)
            .background(
                RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                    .fill(ThemeColors.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                            .strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                    )
            )

            // Search box
            HStack(spacing: ThemeSpacing.xs) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ThemeColors.textSecondary)

                TextField(
                    L10n.text("Szukaj aplikacji…", en: "Search app…"),
                    text: $viewModel.usageSearchQuery
                )
                .textFieldStyle(.plain)
                .font(ThemeTypography.rowPrimary)
                .foregroundStyle(ThemeColors.textPrimary)

                if !viewModel.usageSearchQuery.isEmpty {
                    Button {
                        viewModel.usageSearchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(ThemeColors.textSecondary)
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(CompactInteractiveButtonStyle(cornerRadius: ThemeSpacing.rowCornerRadius))
                    .accessibilityLabel(L10n.text("Wyczyść wyszukiwanie", en: "Clear search"))
                }
            }
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
            .frame(maxWidth: 260)
            .background(
                RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                    .fill(ThemeColors.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                            .strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                    )
            )

            Spacer()

            Button {
                Task {
                    await viewModel.sampleNetworkUsageOnce()
                }
            } label: {
                Label(
                    L10n.text("Próbkuj teraz", en: "Sample Now"),
                    systemImage: "waveform.path.ecg"
                )
            }
            .buttonStyle(GamingButtonStyle(variant: .secondary))

            Button {
                isResetAlertPresented = true
            } label: {
                Label(
                    L10n.text("Wyzeruj", en: "Reset"),
                    systemImage: "trash"
                )
            }
            .buttonStyle(GamingButtonStyle(variant: .destructive))
            .disabled(summary.apps.isEmpty)
        }
    }

    // MARK: - Per-App Table

    private var appsUsageTableCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                HStack(spacing: ThemeSpacing.sm) {
                    Text(L10n.text("APLIKACJA / PROCES", en: "APP / PROCESS"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(L10n.text("POBRANO (↓)", en: "DOWNLOAD (↓)"))
                        .frame(width: 112, alignment: .trailing)
                    Text(L10n.text("WYSŁANO (↑)", en: "UPLOAD (↑)"))
                        .frame(width: 112, alignment: .trailing)
                    Text(L10n.text("ŁĄCZNIE", en: "TOTAL"))
                        .frame(width: 112, alignment: .trailing)
                    Text(L10n.text("UDZIAŁ", en: "SHARE"))
                        .frame(width: 64, alignment: .trailing)
                }
                .font(ThemeTypography.micro)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)
                .padding(.horizontal, ThemeSpacing.sm)
                .padding(.vertical, ThemeSpacing.xs)

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                if viewModel.filteredUsageApps.isEmpty {
                    emptyState
                } else {
                    LazyVStack(spacing: ThemeSpacing.xxs) {
                        ForEach(viewModel.filteredUsageApps) { record in
                            usageRow(for: record)
                        }
                    }
                }
            }
        }
    }

    private func usageRow(for record: AppNetworkUsageRecord) -> some View {
        let isHovered = hoveredAppID == record.id
        let ratio = Double(record.totalBytes) / Double(maxAppBytes)
        let sharePercent = summary.totalBytes > 0
            ? (Double(record.totalBytes) / Double(summary.totalBytes)) * 100.0
            : 0

        return VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
            HStack(spacing: ThemeSpacing.sm) {
                HStack(spacing: ThemeSpacing.sm) {
                    appIcon(for: record)

                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                        Text(record.appName)
                            .font(ThemeTypography.rowPrimary)
                            .foregroundStyle(ThemeColors.textPrimary)
                            .lineLimit(1)

                        if let path = record.appPath {
                            Text(path)
                                .font(ThemeTypography.micro)
                                .foregroundStyle(ThemeColors.textSecondary)
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(ByteFormatter.formatBytes(record.bytesIn))
                    .font(ThemeTypography.rowValue)
                    .monospacedDigit()
                    .foregroundStyle(record.bytesIn > 0 ? ThemeColors.accentCyan : ThemeColors.textSecondary)
                    .frame(width: 112, alignment: .trailing)

                Text(ByteFormatter.formatBytes(record.bytesOut))
                    .font(ThemeTypography.rowValue)
                    .monospacedDigit()
                    .foregroundStyle(record.bytesOut > 0 ? ThemeColors.textPrimary : ThemeColors.textSecondary)
                    .frame(width: 112, alignment: .trailing)

                Text(ByteFormatter.formatBytes(record.totalBytes))
                    .font(ThemeTypography.rowPrimary)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
                    .frame(width: 112, alignment: .trailing)

                Text(ByteFormatter.formatPercent(sharePercent, decimals: 0))
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
                    .frame(width: 64, alignment: .trailing)
            }

            GradientProgressBar(progress: ratio, height: 4)
                .padding(.leading, 36)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, ThemeSpacing.sm)
        .padding(.vertical, ThemeSpacing.xs)
        .background(
            RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                .fill(isHovered ? ThemeColors.bgSurfaceHover : Color.clear)
        )
        .onHover { hovering in
            applyMotion {
                hoveredAppID = hovering ? record.id : (hoveredAppID == record.id ? nil : hoveredAppID)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(record.appName), \(L10n.text("pobrano", en: "downloaded")) \(ByteFormatter.formatBytes(record.bytesIn)), \(L10n.text("wysłano", en: "uploaded")) \(ByteFormatter.formatBytes(record.bytesOut))"
        )
    }

    @ViewBuilder
    private func appIcon(for record: AppNetworkUsageRecord) -> some View {
        if let nsImage = ProcessIconCache.shared.icon(for: record.appPath) {
            Image(nsImage: nsImage)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: 24, height: 24)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                    .fill(ThemeColors.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                            .strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                    )
                Image(systemName: "network")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ThemeColors.textSecondary)
            }
            .frame(width: 24, height: 24)
        }
    }

    private var emptyState: some View {
        VStack(spacing: ThemeSpacing.sm) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 24, weight: .medium))
                .foregroundStyle(ThemeColors.brandGradient)

            Text(
                summary.apps.isEmpty
                    ? L10n.text(
                        "Zbieranie statystyk transferu w tle… Nowe dane pojawią się po wykryciu ruchu sieciowego.",
                        en: "Tracking per-app transfer in the background… Data will appear as network traffic occurs."
                    )
                    : L10n.text("Brak aplikacji pasujących do wyszukiwania", en: "No apps match your search")
            )
            .font(ThemeTypography.rowPrimary)
            .foregroundStyle(ThemeColors.textSecondary)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, ThemeSpacing.xl)
    }

    private func applyMotion(_ update: () -> Void) {
        if reduceMotion {
            update()
        } else {
            withAnimation(.easeOut(duration: 0.15)) {
                update()
            }
        }
    }
}
