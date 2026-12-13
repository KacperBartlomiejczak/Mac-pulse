import SwiftUI

public struct MainWindowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding private var selectedSection: NavigationSection
    @State private var hoveredSection: NavigationSection?

    private let dashboardViewModel: DashboardViewModel
    private let processesViewModel: ProcessesViewModel
    private let diskScannerViewModel: DiskScannerViewModel
    private let junkCleanerViewModel: JunkCleanerViewModel
    private let widgetSettings: WidgetSettingsStore

    public init(
        selectedSection: Binding<NavigationSection>,
        dashboardViewModel: DashboardViewModel,
        processesViewModel: ProcessesViewModel,
        diskScannerViewModel: DiskScannerViewModel,
        junkCleanerViewModel: JunkCleanerViewModel = JunkCleanerViewModel(cleanerProvider: LiveJunkCleanerService()),
        widgetSettings: WidgetSettingsStore
    ) {
        self._selectedSection = selectedSection
        self.dashboardViewModel = dashboardViewModel
        self.processesViewModel = processesViewModel
        self.diskScannerViewModel = diskScannerViewModel
        self.junkCleanerViewModel = junkCleanerViewModel
        self.widgetSettings = widgetSettings
    }

    public var body: some View {
        let mode = widgetSettings.appearanceMode

        HStack(spacing: 0) {
            sidebar

            Rectangle()
                .fill(ThemeColors.borderSubtle)
                .frame(width: 1)

            detailContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        // Przebudowa drzewa widoków po zmianie trybu lub języka.
        .id("\(mode.rawValue)-\(widgetSettings.appLanguage.rawValue)")
        .background {
            if mode == .translucent {
                TranslucentWindowBackground()
                    .ignoresSafeArea()
            } else {
                ThemeColors.bgCanvas
            }
        }
        .background(WindowTransparencyConfigurator(isTranslucent: mode == .translucent))
        .preferredColorScheme(mode.preferredColorScheme)
        .task {
            dashboardViewModel.startMonitoring()
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
            brandHeader

            VStack(spacing: ThemeSpacing.xxs) {
                ForEach(NavigationSection.allCases) { section in
                    sidebarButton(for: section)
                }
            }

            Spacer()

            sidebarFooter
        }
        .padding(ThemeSpacing.md)
        .frame(width: 224)
        .background {
            if widgetSettings.appearanceMode == .translucent {
                ThemeColors.bgElevated
            } else {
                ZStack {
                    Rectangle().fill(.ultraThinMaterial)
                    ThemeColors.bgElevated.opacity(0.75)
                }
            }
        }
    }

    private var brandHeader: some View {
        HStack(spacing: ThemeSpacing.sm) {
            ZStack {
                RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                    .fill(ThemeColors.brandGradient)
                    .frame(width: 36, height: 36)
                    .shadow(color: ThemeColors.brandGlowColor.opacity(0.35), radius: 12, x: 0, y: 2)

                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(ThemeColors.textPrimary)
            }

            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text("MacPulse")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(ThemeColors.textPrimary)
                Text("System Monitor")
                    .font(ThemeTypography.micro)
                    .foregroundStyle(ThemeColors.textSecondary)
            }
        }
        .padding(.top, ThemeSpacing.md)
    }

    private func sidebarButton(for section: NavigationSection) -> some View {
        let isSelected = selectedSection == section
        let isHovered = hoveredSection == section

        return Button {
            if reduceMotion {
                selectedSection = section
            } else {
                withAnimation(.easeOut(duration: 0.15)) {
                    selectedSection = section
                }
            }
        } label: {
            HStack(spacing: ThemeSpacing.sm) {
                Image(systemName: section.systemImage)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isSelected ? AnyShapeStyle(ThemeColors.textPrimary) : AnyShapeStyle(ThemeColors.textSecondary))
                    .frame(width: 20)

                Text(section.title)
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)

                Spacer()
            }
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
            .background {
                let shape = RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                if isSelected {
                    shape
                        .fill(ThemeColors.brandGradient.opacity(0.24))
                        .overlay(shape.strokeBorder(ThemeColors.borderAccent, lineWidth: 1))
                } else if isHovered {
                    shape.fill(ThemeColors.bgSurfaceHover)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            let nextHover: NavigationSection? = hovering ? section : (hoveredSection == section ? nil : hoveredSection)
            if reduceMotion {
                hoveredSection = nextHover
            } else {
                withAnimation(.easeOut(duration: 0.15)) {
                    hoveredSection = nextHover
                }
            }
        }
    }

    private var sidebarFooter: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
            Divider()
                .overlay(ThemeColors.borderSubtle)
                .padding(.bottom, ThemeSpacing.xs)

            if let snapshot = dashboardViewModel.latestSnapshot {
                HStack {
                    Text("CPU")
                        .font(ThemeTypography.micro)
                        .foregroundStyle(ThemeColors.textSecondary)
                    Spacer()
                    Text(ByteFormatter.formatPercent(snapshot.cpu.totalUsagePercent, decimals: 0))
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                }
                HStack {
                    Text("RAM")
                        .font(ThemeTypography.micro)
                        .foregroundStyle(ThemeColors.textSecondary)
                    Spacer()
                    Text(ByteFormatter.formatPercent(snapshot.memory.usagePercent, decimals: 0))
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                }
            }
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        switch selectedSection {
        case .dashboard:
            DashboardView(viewModel: dashboardViewModel)
        case .processes:
            ProcessesView(viewModel: processesViewModel)
        case .diskScanner:
            DiskScannerView(viewModel: diskScannerViewModel)
        case .junkCleaner:
            JunkCleanerView(viewModel: junkCleanerViewModel)
        case .settings:
            SettingsView(
                settings: widgetSettings,
                dashboardViewModel: dashboardViewModel
            )
        }
    }
}
