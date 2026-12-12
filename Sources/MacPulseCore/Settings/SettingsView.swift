import SwiftUI

public struct SettingsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable private var settings: WidgetSettingsStore
    private let dashboardViewModel: DashboardViewModel

    public init(
        settings: WidgetSettingsStore,
        dashboardViewModel: DashboardViewModel
    ) {
        self.settings = settings
        self.dashboardViewModel = dashboardViewModel
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
                headerSection

                desktopWidgetsCard

                desktopBehaviorCard

                menuBarWidgetsCard
            }
            .padding(ThemeSpacing.xl)
        }
        .background(ThemeColors.bgCanvas)
        .preferredColorScheme(.dark)
    }

    private var headerSection: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text("Ustawienia")
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text("Konfiguracja widgetów pulpitu oraz osobnych wskaźników w pasku Menu Bar")
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            HStack(spacing: ThemeSpacing.xs) {
                Button {
                    settings.enableAllDesktopWidgets()
                } label: {
                    Label("Pokaż wszystkie", systemImage: "square.grid.2x2.fill")
                }
                .buttonStyle(GamingButtonStyle(variant: .primary))

                Button {
                    settings.disableAllDesktopWidgets()
                } label: {
                    Text("Ukryj pulpit")
                }
                .buttonStyle(GamingButtonStyle(variant: .secondary))
                .disabled(settings.enabledDesktopWidgets.isEmpty)
            }
        }
    }

    private var desktopWidgetsCard: some View {
        GlassCard(isHighlighted: !settings.enabledDesktopWidgets.isEmpty) {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                HStack {
                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                        Text("WIDGETY NA PULPICIE")
                            .font(ThemeTypography.cardHeader)
                            .tracking(0.5)
                            .foregroundStyle(ThemeColors.textSecondary)

                        Text("Wybierz osobne kafelki wyświetlane bezpośrednio na pulpicie z odświeżaniem co 1s")
                            .font(ThemeTypography.caption)
                            .foregroundStyle(ThemeColors.textTertiary)
                    }

                    Spacer()

                    Text("\(settings.enabledDesktopWidgets.count) / \(WidgetMetricKind.allCases.count) aktywne")
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(
                            settings.enabledDesktopWidgets.isEmpty
                                ? ThemeColors.textTertiary
                                : ThemeColors.statusOptimal
                        )
                        .padding(.horizontal, ThemeSpacing.xs)
                        .padding(.vertical, ThemeSpacing.xxs)
                        .background(
                            Capsule()
                                .fill(ThemeColors.bgSurfaceHover)
                        )
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                VStack(spacing: ThemeSpacing.xs) {
                    ForEach(WidgetMetricKind.allCases) { kind in
                        metricToggleRow(
                            kind: kind,
                            previewText: livePreviewText(for: kind),
                            isOn: Binding(
                                get: { settings.isDesktopWidgetEnabled(kind) },
                                set: { settings.setDesktopWidget(kind, enabled: $0) }
                            )
                        )
                    }
                }
            }
        }
    }

    private var desktopBehaviorCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                    Text("ZACHOWANIE I WYGLĄD WIDGETÓW PULPITU")
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textSecondary)

                    Text("Dostosuj poziom okien, styl kafelków, przezroczystość oraz blokadę pozycji")
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textTertiary)
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                    Text("Poziom wyświetlania")
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)

                    HStack(spacing: ThemeSpacing.sm) {
                        ForEach(DesktopWidgetPlacementMode.allCases) { mode in
                            selectableOptionCard(
                                title: mode.title,
                                subtitle: mode.description,
                                systemImage: mode == .desktop ? "macwindow.on.rectangle" : "square.stack.3d.up.fill",
                                isSelected: settings.placementMode == mode
                            ) {
                                selectWithMotion {
                                    settings.placementMode = mode
                                }
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                    Text("Styl i rozmiar kafelków")
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)

                    HStack(spacing: ThemeSpacing.sm) {
                        ForEach(DesktopWidgetStyle.allCases) { style in
                            selectableOptionCard(
                                title: style.title,
                                subtitle: style.description,
                                systemImage: style == .compact ? "rectangle.compress.vertical" : "chart.xyaxis.line",
                                isSelected: settings.widgetStyle == style
                            ) {
                                selectWithMotion {
                                    settings.widgetStyle = style
                                }
                            }
                        }
                    }
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                HStack(spacing: ThemeSpacing.md) {
                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                        Text("Przezroczystość tła")
                            .font(ThemeTypography.rowPrimary)
                            .foregroundStyle(ThemeColors.textPrimary)
                        Text("Kontroluje nasycenie ciemnego szkła pod widgetami")
                            .font(ThemeTypography.caption)
                            .foregroundStyle(ThemeColors.textTertiary)
                    }

                    Spacer()

                    Slider(
                        value: $settings.widgetOpacity,
                        in: WidgetSettingsStore.minOpacity...WidgetSettingsStore.maxOpacity,
                        step: 0.05
                    )
                    .tint(ThemeColors.accentPurple)
                    .frame(width: 180)

                    Text("\(Int((settings.widgetOpacity * 100).rounded()))%")
                        .font(ThemeTypography.rowPrimary)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                        .frame(width: 44, alignment: .trailing)
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                HStack(spacing: ThemeSpacing.md) {
                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                        Text("Zablokuj pozycję na pulpicie")
                            .font(ThemeTypography.rowPrimary)
                            .foregroundStyle(ThemeColors.textPrimary)
                        Text("Wyłącza przeciąganie kafelków myszką, aby uniknąć przypadkowego przesunięcia")
                            .font(ThemeTypography.caption)
                            .foregroundStyle(ThemeColors.textTertiary)
                    }

                    Spacer()

                    Toggle("Zablokuj pozycję", isOn: $settings.isPositionLocked)
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .tint(ThemeColors.accentPurple)
                }

                HStack {
                    Spacer()

                    Button {
                        settings.resetPositions()
                    } label: {
                        Label("Resetuj pozycje widgetów", systemImage: "arrow.counterclockwise")
                    }
                    .buttonStyle(GamingButtonStyle(variant: .secondary))
                }
            }
        }
    }

    private var menuBarWidgetsCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                HStack {
                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                        Text("GÓRNY PASEK MENU BAR")
                            .font(ThemeTypography.cardHeader)
                            .tracking(0.5)
                            .foregroundStyle(ThemeColors.textSecondary)

                        Text("Osobne wskaźniki w górnym pasku macOS. Gdy wszystkie są wyłączone, pozostaje główna ikona MacPulse.")
                            .font(ThemeTypography.caption)
                            .foregroundStyle(ThemeColors.textTertiary)
                    }

                    Spacer()

                    Text("\(settings.enabledMenuBarWidgets.count) / \(WidgetMetricKind.allCases.count) w pasku")
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textSecondary)
                        .padding(.horizontal, ThemeSpacing.xs)
                        .padding(.vertical, ThemeSpacing.xxs)
                        .background(
                            Capsule()
                                .fill(ThemeColors.bgSurfaceHover)
                        )
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                VStack(spacing: ThemeSpacing.xs) {
                    ForEach(WidgetMetricKind.allCases) { kind in
                        metricToggleRow(
                            kind: kind,
                            previewText: MenuBarMetricFormatter.label(
                                for: kind,
                                snapshot: dashboardViewModel.latestSnapshot
                            ),
                            isOn: Binding(
                                get: { settings.isMenuBarWidgetEnabled(kind) },
                                set: { settings.setMenuBarWidget(kind, enabled: $0) }
                            )
                        )
                    }
                }
            }
        }
    }

    private func metricToggleRow(
        kind: WidgetMetricKind,
        previewText: String,
        isOn: Binding<Bool>
    ) -> some View {
        let shape = RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)

        return HStack(spacing: ThemeSpacing.sm) {
            ZStack {
                RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                    .fill(
                        isOn.wrappedValue
                            ? AnyShapeStyle(ThemeColors.brandGradient.opacity(0.24))
                            : AnyShapeStyle(ThemeColors.bgSurfaceHover)
                    )
                    .frame(width: 32, height: 32)

                Image(systemName: kind.systemImage)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(
                        isOn.wrappedValue
                            ? AnyShapeStyle(ThemeColors.textPrimary)
                            : AnyShapeStyle(ThemeColors.textSecondary)
                    )
            }

            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(kind.title)
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(kind.subtitle)
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textTertiary)
            }

            Spacer()

            Text(previewText)
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textSecondary)
                .padding(.horizontal, ThemeSpacing.xs)
                .padding(.vertical, ThemeSpacing.xxs)
                .background(
                    Capsule()
                        .fill(ThemeColors.bgCanvas.opacity(0.7))
                        .overlay(Capsule().strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
                )

            Toggle(kind.title, isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .tint(ThemeColors.accentPurple)
        }
        .padding(.horizontal, ThemeSpacing.sm)
        .padding(.vertical, ThemeSpacing.xs)
        .background(
            shape.fill(ThemeColors.bgCanvas.opacity(0.35))
        )
        .overlay(
            shape.strokeBorder(
                isOn.wrappedValue ? ThemeColors.borderAccent : ThemeColors.borderSubtle,
                lineWidth: 1
            )
        )
    }

    private func selectableOptionCard(
        title: String,
        subtitle: String,
        systemImage: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: ThemeSpacing.sm) {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(
                        isSelected
                            ? AnyShapeStyle(ThemeColors.brandGradient)
                            : AnyShapeStyle(ThemeColors.textSecondary)
                    )
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                    Text(title)
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)

                    Text(subtitle)
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 0)
            }
            .padding(ThemeSpacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(
            SelectableCardButtonStyle(
                isSelected: isSelected,
                cornerRadius: ThemeSpacing.controlCornerRadius,
                unselectedBackground: ThemeColors.bgCanvas.opacity(0.4)
            )
        )
    }

    private func livePreviewText(for kind: WidgetMetricKind) -> String {
        guard let snapshot = dashboardViewModel.latestSnapshot else {
            return "--"
        }

        switch kind {
        case .cpu:
            return ByteFormatter.formatPercent(snapshot.cpu.totalUsagePercent, decimals: 1)
        case .memory:
            return "\(ByteFormatter.formatBytes(snapshot.memory.usedBytes)) (\(ByteFormatter.formatPercent(snapshot.memory.usagePercent, decimals: 0)))"
        case .disk:
            return "\(ByteFormatter.formatPercent(snapshot.disk.usagePercent, decimals: 0)) • \(ByteFormatter.formatRate(snapshot.disk.totalThroughputBytesPerSecond))"
        case .network:
            return "↓ \(ByteFormatter.formatRate(snapshot.network.downloadBytesPerSecond)) ↑ \(ByteFormatter.formatRate(snapshot.network.uploadBytesPerSecond))"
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
