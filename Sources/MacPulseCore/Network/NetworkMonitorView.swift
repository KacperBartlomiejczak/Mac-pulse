import SwiftUI

public struct NetworkMonitorView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable private var viewModel: NetworkMonitorViewModel
    @State private var hoveredConnectionID: String?
    @State private var copiedLabel: String?

    public init(viewModel: NetworkMonitorViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
                headerSection

                tabSwitcher

                if viewModel.selectedTab == .liveConnections {
                    wifiStatusRow

                    controlsBar

                    connectionsTableCard
                } else {
                    NetworkUsageStatsView(viewModel: viewModel)
                }
            }
            .padding(ThemeSpacing.xl)
        }
        .background(ThemeColors.bgCanvas)
        .preferredColorScheme(AppearanceMode.current.preferredColorScheme)
        .onAppear {
            viewModel.startMonitoring()
            viewModel.startUsageTracking()
        }
        .onDisappear {
            viewModel.stopMonitoring()
        }
    }

    private var tabSwitcher: some View {
        HStack(spacing: ThemeSpacing.xxs) {
            ForEach(NetworkViewTab.allCases) { tab in
                let isSelected = viewModel.selectedTab == tab
                Button {
                    selectWithMotion {
                        viewModel.selectedTab = tab
                    }
                } label: {
                    HStack(spacing: ThemeSpacing.xs) {
                        Image(systemName: tab == .liveConnections ? "dot.radiowaves.left.and.right" : "chart.bar.doc.horizontal")
                            .font(.system(size: 12, weight: .semibold))
                        Text(tab.title)
                            .font(ThemeTypography.rowPrimary)
                    }
                    .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)
                    .padding(.horizontal, ThemeSpacing.md)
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
    }

    private var headerSection: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(L10n.text("Sieć i połączenia", en: "Network & Connections"))
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(L10n.text(
                    "Status Wi-Fi, adresy IP oraz aktywne gniazda TCP/UDP procesów w czasie rzeczywistym",
                    en: "Live Wi-Fi signal status, IP addresses, and active per-process TCP/UDP connections"
                ))
                .font(ThemeTypography.caption)
                .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            HStack(spacing: ThemeSpacing.xs) {
                Button {
                    Task {
                        await viewModel.refreshOnce()
                        await viewModel.refreshPublicIP()
                    }
                } label: {
                    Label(
                        L10n.text("Odśwież", en: "Refresh"),
                        systemImage: "arrow.clockwise"
                    )
                }
                .buttonStyle(GamingButtonStyle(variant: .secondary))

                Button {
                    viewModel.toggleMonitoring()
                } label: {
                    Label(
                        viewModel.isMonitoring
                            ? L10n.text("Pauza", en: "Pause")
                            : L10n.text("Wznów", en: "Resume"),
                        systemImage: viewModel.isMonitoring ? "pause.fill" : "play.fill"
                    )
                }
                .buttonStyle(GamingButtonStyle(variant: .primary))
            }
        }
    }

    private var wifiStatusRow: some View {
        let wifi = viewModel.wifiStatus
        let rssiValue = wifi.rssiDbm.map { "\($0) dBm" } ?? "—"
        let rssiSubtitle: String = {
            if let channel = wifi.channelNumber {
                return "\(wifi.signalQualityLabel) · \(L10n.text("Kanał", en: "Ch")) \(channel)"
            }
            return wifi.signalQualityLabel
        }()

        let linkValue = wifi.transmitRateMbps.map { String(format: "%.0f Mbps", $0) } ?? "—"
        let linkSubtitle = wifi.ssid ?? "\(L10n.text("Interfejs", en: "Interface")) \(wifi.interfaceName)"

        return HStack(spacing: ThemeSpacing.md) {
            wifiKPICard(
                header: L10n.text("SYGNAŁ WI-FI", en: "WI-FI SIGNAL"),
                value: rssiValue,
                subtitle: rssiSubtitle,
                systemImage: "wifi",
                accentColor: loadColor(for: wifi.signalLoadLevel),
                copyValue: nil
            )

            wifiKPICard(
                header: L10n.text("PRĘDKOŚĆ LINKU", en: "LINK SPEED"),
                value: linkValue,
                subtitle: linkSubtitle,
                systemImage: "bolt.horizontal.fill",
                accentColor: ThemeColors.accentCyan,
                copyValue: nil
            )

            wifiKPICard(
                header: L10n.text("LOKALNE IP", en: "LOCAL IP"),
                value: wifi.localIPv4 ?? "—",
                subtitle: "\(wifi.interfaceName) · IPv4",
                systemImage: "network",
                accentColor: ThemeColors.accentPurple,
                copyValue: wifi.localIPv4
            )

            wifiKPICard(
                header: L10n.text("PUBLICZNE IP", en: "PUBLIC IP"),
                value: wifi.publicIPv4 ?? (viewModel.isFetchingPublicIP ? "…" : "—"),
                subtitle: copiedLabel != nil && copiedLabel == wifi.publicIPv4
                    ? L10n.text("Skopiowano do schowka", en: "Copied to clipboard")
                    : L10n.text("Zewnętrzny adres sieci", en: "External network address"),
                systemImage: "globe",
                accentColor: ThemeColors.accentBlue,
                copyValue: wifi.publicIPv4
            )
        }
    }

    private func wifiKPICard(
        header: String,
        value: String,
        subtitle: String,
        systemImage: String,
        accentColor: Color,
        copyValue: String?
    ) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: systemImage)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(accentColor)

                    Text(header)
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textSecondary)

                    Spacer(minLength: 0)

                    if let copyValue {
                        Button {
                            copyIP(copyValue)
                        } label: {
                            Image(systemName: copiedLabel == copyValue ? "checkmark" : "doc.on.doc")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(copiedLabel == copyValue ? ThemeColors.statusOptimal : ThemeColors.textSecondary)
                                .frame(width: 24, height: 24)
                        }
                        .buttonStyle(CompactInteractiveButtonStyle(cornerRadius: ThemeSpacing.rowCornerRadius))
                        .accessibilityLabel(L10n.text("Kopiuj adres IP", en: "Copy IP address"))
                    }
                }

                Text(value)
                    .font(ThemeTypography.kpiValue)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .truncationMode(.tail)

                Text(subtitle)
                    .font(ThemeTypography.caption)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var controlsBar: some View {
        HStack(spacing: ThemeSpacing.md) {
            HStack(spacing: ThemeSpacing.xs) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ThemeColors.textSecondary)

                TextField(
                    L10n.text("Szukaj procesu, PID, hosta lub portu…", en: "Search process, PID, host, or port…"),
                    text: $viewModel.searchQuery
                )
                .textFieldStyle(.plain)
                .font(ThemeTypography.rowPrimary)
                .foregroundStyle(ThemeColors.textPrimary)

                if !viewModel.searchQuery.isEmpty {
                    Button {
                        viewModel.searchQuery = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(ThemeColors.textSecondary)
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(CompactInteractiveButtonStyle(cornerRadius: ThemeSpacing.rowCornerRadius))
                    .accessibilityLabel(L10n.text("Wyczyść filtr", en: "Clear search"))
                }
            }
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
            .frame(maxWidth: 320)
            .background(
                RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                    .fill(ThemeColors.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                            .strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                    )
            )

            HStack(spacing: ThemeSpacing.xs) {
                ForEach(NetworkConnectionFilter.allCases) { filter in
                    let isSelected = viewModel.selectedFilter == filter
                    Button {
                        selectWithMotion {
                            viewModel.selectedFilter = filter
                        }
                    } label: {
                        Text(filter.title)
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

            Spacer()

            Text(L10n.text(
                "\(viewModel.filteredConnections.count) połączeń · \(viewModel.uniqueProcessCount) procesów",
                en: "\(viewModel.filteredConnections.count) connections · \(viewModel.uniqueProcessCount) processes"
            ))
            .font(ThemeTypography.micro)
            .monospacedDigit()
            .foregroundStyle(ThemeColors.textSecondary)
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
            .background(ThemeColors.bgSurfaceHover, in: Capsule())
        }
    }

    private var connectionsTableCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                // Table header
                HStack(spacing: ThemeSpacing.sm) {
                    Text(L10n.text("PROCES / PID", en: "PROCESS / PID"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(L10n.text("PROTO", en: "PROTO"))
                        .frame(width: 56, alignment: .leading)
                    Text(L10n.text("LOKALNY ADRES", en: "LOCAL ENDPOINT"))
                        .frame(width: 168, alignment: .leading)
                    Text(L10n.text("ZDALNY HOST / IP", en: "REMOTE HOST / IP"))
                        .frame(width: 212, alignment: .leading)
                    Text(L10n.text("STAN", en: "STATE"))
                        .frame(width: 108, alignment: .trailing)
                }
                .font(ThemeTypography.micro)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)
                .padding(.horizontal, ThemeSpacing.sm)
                .padding(.vertical, ThemeSpacing.xs)

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                if viewModel.filteredConnections.isEmpty {
                    VStack(spacing: ThemeSpacing.sm) {
                        Image(systemName: "network.slash")
                            .font(.system(size: 24, weight: .medium))
                            .foregroundStyle(ThemeColors.brandGradient)

                        Text(
                            viewModel.connections.isEmpty
                                ? L10n.text("Skanowanie aktywnych połączeń sieciowych…", en: "Scanning active network connections…")
                                : L10n.text("Brak połączeń pasujących do filtra", en: "No connections match the current filter")
                        )
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, ThemeSpacing.xl)
                } else {
                    LazyVStack(spacing: ThemeSpacing.xxs) {
                        ForEach(viewModel.filteredConnections.prefix(200)) { entry in
                            connectionRow(for: entry)
                        }
                    }
                }
            }
        }
    }

    private func connectionRow(for entry: NetworkConnectionEntry) -> some View {
        let isHovered = hoveredConnectionID == entry.id

        return HStack(spacing: ThemeSpacing.sm) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(entry.processName)
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)

                Text("PID \(entry.pid)")
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(entry.protocolKind.rawValue)
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textPrimary)
                .padding(.horizontal, ThemeSpacing.xs)
                .padding(.vertical, ThemeSpacing.xxs)
                .background(ThemeColors.bgSurfaceHover, in: Capsule())
                .frame(width: 56, alignment: .leading)

            Text(entry.formattedLocalEndpoint)
                .font(ThemeTypography.caption)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textSecondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(width: 168, alignment: .leading)

            Text(entry.formattedRemoteEndpoint)
                .font(ThemeTypography.caption)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textPrimary)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(width: 212, alignment: .leading)

            HStack(spacing: ThemeSpacing.xxs) {
                Circle()
                    .fill(stateColor(for: entry.state))
                    .frame(width: 8, height: 8)
                    .accessibilityHidden(true)

                Text(entry.state.displayTitle)
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)
            }
            .frame(width: 108, alignment: .trailing)
        }
        .padding(.horizontal, ThemeSpacing.sm)
        .padding(.vertical, ThemeSpacing.xs)
        .background(
            RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                .fill(isHovered ? ThemeColors.bgSurfaceHover : Color.clear)
        )
        .onHover { hovering in
            hoveredConnectionID = hovering ? entry.id : (hoveredConnectionID == entry.id ? nil : hoveredConnectionID)
        }
    }

    private func loadColor(for level: ResourceLoadLevel) -> Color {
        switch level {
        case .optimal:
            ThemeColors.statusOptimal
        case .elevated:
            ThemeColors.statusElevated
        case .critical:
            ThemeColors.statusCritical
        }
    }

    private func stateColor(for state: NetworkConnectionState) -> Color {
        switch state {
        case .established:
            ThemeColors.statusOptimal
        case .listen:
            ThemeColors.accentPurple
        case .closeWait, .timeWait, .synSent:
            ThemeColors.statusElevated
        case .other:
            ThemeColors.accentCyan
        }
    }

    private func copyIP(_ ip: String) {
        viewModel.copyToClipboard(ip)
        selectWithMotion {
            copiedLabel = ip
        }
        Task {
            try? await Task.sleep(for: .seconds(2))
            if copiedLabel == ip {
                selectWithMotion {
                    copiedLabel = nil
                }
            }
        }
    }

    private func selectWithMotion(_ update: () -> Void) {
        if reduceMotion {
            update()
        } else {
            withAnimation(.easeOut(duration: 0.15)) {
                update()
            }
        }
    }
}
