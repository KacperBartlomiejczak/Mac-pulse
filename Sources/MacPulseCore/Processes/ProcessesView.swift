import SwiftUI

public struct ProcessesView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable private var viewModel: ProcessesViewModel

    public init(viewModel: ProcessesViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
            headerSection
            summaryStrip
            toolbarSection

            if let banner = viewModel.statusBannerMessage {
                statusBanner(banner)
            }

            processTableCard
        }
        .padding(ThemeSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(ThemeColors.bgCanvas)
        .preferredColorScheme(AppearanceMode.current.preferredColorScheme)
        .task {
            viewModel.startMonitoring()
        }
        .onDisappear {
            viewModel.stopMonitoring()
        }
        .alert(
            viewModel.pendingTermination?.mode.title ?? L10n.text("Zakończ proces", en: "Quit Process"),
            isPresented: Binding(
                get: { viewModel.pendingTermination != nil },
                set: { isPresented in
                    if !isPresented {
                        viewModel.cancelTermination()
                    }
                }
            ),
            presenting: viewModel.pendingTermination
        ) { request in
            Button(L10n.text("Anuluj", en: "Cancel"), role: .cancel) {
                viewModel.cancelTermination()
            }
            Button(request.mode.title, role: .destructive) {
                Task {
                    await viewModel.confirmTermination()
                }
            }
        } message: { request in
            if request.mode == .force {
                Text(L10n.text(
                    "Czy na pewno chcesz wymusić zakończenie „\(request.process.name)” (PID \(request.process.pid))? Niezapisane dane mogą zostać utracone.",
                    en: "Are you sure you want to force quit “\(request.process.name)” (PID \(request.process.pid))? Unsaved changes may be lost."
                ))
            } else {
                Text(L10n.text(
                    "Czy na pewno chcesz zakończyć „\(request.process.name)” (PID \(request.process.pid))?",
                    en: "Are you sure you want to quit “\(request.process.name)” (PID \(request.process.pid))?"
                ))
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(L10n.text("Procesy", en: "Processes"))
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(L10n.text(
                    "Szczegółowe zużycie CPU, Energii, RAM, Dysku I/O i Sieci per aplikacja i proces",
                    en: "Detailed CPU, Energy Impact, RAM, Disk I/O, and Network usage per app and process"
                ))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            HStack(spacing: ThemeSpacing.xs) {
                Circle()
                    .fill(viewModel.isMonitoring ? ThemeColors.statusOptimal : ThemeColors.textTertiary)
                    .frame(width: 8, height: 8)
                Text(
                    viewModel.isMonitoring
                        ? L10n.text("Na żywo • 2 s", en: "Live • 2 s")
                        : L10n.text("Wstrzymano", en: "Paused")
                )
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
            }
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
            .background(
                Capsule()
                    .fill(ThemeColors.bgElevated)
                    .overlay(Capsule().strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
            )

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

    // MARK: - Summary Strip

    private var summaryStrip: some View {
        HStack(spacing: ThemeSpacing.md) {
            runningAppsStatusCard

            summaryCard(
                title: L10n.text("NAJWYŻSZE CPU", en: "TOP CPU"),
                value: viewModel.topCPUProcess.map { ByteFormatter.formatUnclampedPercent($0.cpuPercent) } ?? "0.0%",
                detail: viewModel.topCPUProcess?.name ?? L10n.text("Brak danych", en: "No data"),
                accent: ThemeColors.accentPurple
            )

            summaryCard(
                title: L10n.text("NAJWIĘKSZY RAM", en: "TOP MEMORY"),
                value: viewModel.topMemoryProcess.map { ByteFormatter.formatBytes($0.memoryBytes) } ?? "0 B",
                detail: viewModel.topMemoryProcess?.name ?? L10n.text("Brak danych", en: "No data"),
                accent: ThemeColors.accentCyan
            )

            summaryCard(
                title: L10n.text("NAJWYŻSZA ENERGIA", en: "TOP ENERGY"),
                value: viewModel.topEnergyProcess.map { String(format: "%.1f", $0.energyImpact) } ?? "0.0",
                detail: viewModel.topEnergyProcess?.name ?? L10n.text("Brak danych", en: "No data"),
                accent: ThemeColors.statusElevated
            )
        }
    }

    private var runningAppsStatusCard: some View {
        let isAppsMode = viewModel.filterMode == .applications

        return Button {
            if reduceMotion {
                viewModel.toggleRunningApplicationsMode()
            } else {
                withAnimation(.easeOut(duration: 0.14)) {
                    viewModel.toggleRunningApplicationsMode()
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                HStack(spacing: ThemeSpacing.xs) {
                    Circle()
                        .fill(isAppsMode ? ThemeColors.accentPurple : ThemeColors.accentBlue)
                        .frame(width: 8, height: 8)
                    Text(L10n.text("OTWARTE APLIKACJE", en: "RUNNING APPS"))
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(isAppsMode ? ThemeColors.textPrimary : ThemeColors.textSecondary)

                    Spacer(minLength: ThemeSpacing.xs)

                    Image(systemName: isAppsMode ? "checkmark.circle.fill" : "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isAppsMode ? ThemeColors.accentCyan : ThemeColors.textTertiary)
                }

                Text("\(viewModel.runningApplicationCount)")
                    .font(ThemeTypography.kpiValue)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)

                Text(
                    isAppsMode
                        ? L10n.text(
                            "\(viewModel.processCount) procesów • kliknij, aby pokazać wszystkie",
                            en: "\(viewModel.processCount) processes • click to show all"
                        )
                        : L10n.text(
                            "\(viewModel.processCount) procesów • kliknij, aby rozwinąć aplikacje",
                            en: "\(viewModel.processCount) processes • click to expand apps"
                        )
                )
                    .font(ThemeTypography.caption)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .padding(ThemeSpacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(
            SelectableCardButtonStyle(
                isSelected: isAppsMode,
                cornerRadius: ThemeSpacing.cardCornerRadius,
                unselectedBackground: ThemeColors.bgElevated
            )
        )
        .shadow(
            color: isAppsMode ? ThemeColors.brandGlowColor.opacity(0.28) : .clear,
            radius: isAppsMode ? 14 : 0,
            y: isAppsMode ? 6 : 0
        )
        .accessibilityLabel(L10n.text(
            "Otwarte aplikacje: \(viewModel.runningApplicationCount), łącznie \(viewModel.processCount) procesów",
            en: "Running apps: \(viewModel.runningApplicationCount), total \(viewModel.processCount) processes"
        ))
        .accessibilityHint(
            isAppsMode
                ? L10n.text("Kliknij, aby wyświetlić wszystkie procesy", en: "Click to show all processes")
                : L10n.text("Kliknij, aby wyświetlić otwarte aplikacje i ich podprocesy", en: "Click to show running apps and their subprocesses")
        )
    }

    private func summaryCard(title: String, value: String, detail: String, accent: Color) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                HStack(spacing: ThemeSpacing.xs) {
                    Circle()
                        .fill(accent)
                        .frame(width: 8, height: 8)
                    Text(title)
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textSecondary)
                }

                Text(value)
                    .font(ThemeTypography.kpiValue)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)

                Text(detail)
                    .font(ThemeTypography.caption)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Toolbar (Search + Filters)

    private var toolbarSection: some View {
        HStack(spacing: ThemeSpacing.md) {
            HStack(spacing: ThemeSpacing.xs) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ThemeColors.textTertiary)

                TextField(
                    L10n.text("Szukaj aplikacji, PID lub ścieżki...", en: "Search app, PID, or path..."),
                    text: $viewModel.searchText
                )
                    .textFieldStyle(.plain)
                    .font(ThemeTypography.rowValue)
                    .foregroundStyle(ThemeColors.textPrimary)

                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(ThemeColors.textTertiary)
                            .frame(width: 20, height: 20)
                    }
                    .buttonStyle(CompactInteractiveButtonStyle())
                    .accessibilityLabel(L10n.text("Wyczyść wyszukiwanie", en: "Clear search"))
                    .help(L10n.text("Wyczyść wyszukiwanie", en: "Clear search"))
                }
            }
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
            .background {
                let shape = RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                shape
                    .fill(ThemeColors.bgElevated)
                    .overlay(shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
            }
            .frame(maxWidth: 340)

            HStack(spacing: ThemeSpacing.xxs) {
                ForEach(ProcessFilterMode.allCases) { mode in
                    filterPill(for: mode)
                }
            }
            .padding(ThemeSpacing.xxs)
            .background {
                let shape = RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                shape
                    .fill(ThemeColors.bgElevated)
                    .overlay(shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
            }

            Spacer()

            if viewModel.filterMode == .applications && viewModel.hasExpandableApplications {
                Button {
                    let toggleAction = {
                        if viewModel.areAllApplicationsExpanded {
                            viewModel.collapseAllApplications()
                        } else {
                            viewModel.expandAllApplications()
                        }
                    }
                    if reduceMotion {
                        toggleAction()
                    } else {
                        withAnimation(.spring(duration: 0.3, bounce: 0.15)) {
                            toggleAction()
                        }
                    }
                } label: {
                    HStack(spacing: ThemeSpacing.xxs) {
                        Image(
                            systemName: viewModel.areAllApplicationsExpanded
                                ? "rectangle.compress.vertical"
                                : "rectangle.expand.vertical"
                        )
                        .font(.system(size: 11, weight: .semibold))
                        Text(
                            viewModel.areAllApplicationsExpanded
                                ? L10n.text("Zwiń wszystkie", en: "Collapse All")
                                : L10n.text("Rozwiń wszystkie", en: "Expand All")
                        )
                            .font(ThemeTypography.caption)
                    }
                    .foregroundStyle(ThemeColors.textSecondary)
                    .padding(.horizontal, ThemeSpacing.sm)
                    .padding(.vertical, ThemeSpacing.xxs)
                }
                .buttonStyle(CompactInteractiveButtonStyle(showsIdleBackground: true))
            }

            Text(L10n.text("\(viewModel.displayedResultCount) wyników", en: "\(viewModel.displayedResultCount) results"))
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textSecondary)
        }
    }

    private func filterPill(for mode: ProcessFilterMode) -> some View {
        let isSelected = viewModel.filterMode == mode

        return Button {
            if reduceMotion {
                viewModel.filterMode = mode
            } else {
                withAnimation(.easeOut(duration: 0.14)) {
                    viewModel.filterMode = mode
                }
            }
        } label: {
            Text(mode.title)
                .font(ThemeTypography.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)
                .padding(.horizontal, ThemeSpacing.sm)
                .padding(.vertical, ThemeSpacing.xxs)
        }
        .buttonStyle(CompactInteractiveButtonStyle(isSelected: isSelected))
    }

    private func statusBanner(_ message: String) -> some View {
        HStack(spacing: ThemeSpacing.sm) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(ThemeColors.accentCyan)

            Text(message)
                .font(ThemeTypography.caption)
                .foregroundStyle(ThemeColors.textPrimary)

            Spacer()

            Button {
                viewModel.clearStatusBanner()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ThemeColors.textSecondary)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(CompactInteractiveButtonStyle())
            .accessibilityLabel(L10n.text("Zamknij komunikat", en: "Dismiss banner"))
            .help(L10n.text("Zamknij", en: "Dismiss"))
        }
        .padding(.horizontal, ThemeSpacing.md)
        .padding(.vertical, ThemeSpacing.xs)
        .background {
            let shape = RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
            shape
                .fill(ThemeColors.bgElevated)
                .overlay(shape.strokeBorder(ThemeColors.borderAccent, lineWidth: 1))
        }
    }

    // MARK: - Process Table

    private var processTableCard: some View {
        GlassCard {
            VStack(spacing: 0) {
                tableHeader
                    .padding(.bottom, ThemeSpacing.xs)

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                if viewModel.filterMode == .applications {
                    if viewModel.applicationGroups.isEmpty {
                        emptyState
                    } else {
                        ScrollView {
                            LazyVStack(spacing: ThemeSpacing.xxs) {
                                ForEach(viewModel.applicationGroups) { group in
                                    ProcessApplicationGroupRowView(
                                        group: group,
                                        isExpanded: viewModel.isApplicationExpanded(group.id),
                                        selectedProcessID: viewModel.selectedProcessID,
                                        onToggleExpand: {
                                            viewModel.toggleApplicationExpansion(for: group.id)
                                        },
                                        onSelectProcess: { pid in
                                            viewModel.selectedProcessID = pid
                                        },
                                        onRevealInFinder: { entry in
                                            viewModel.revealInFinder(process: entry)
                                        },
                                        onTerminate: { entry, mode in
                                            viewModel.requestTermination(for: entry, mode: mode)
                                        }
                                    )
                                }
                            }
                            .padding(.top, ThemeSpacing.xs)
                        }
                    }
                } else if viewModel.filteredProcesses.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: ThemeSpacing.xxs) {
                            ForEach(viewModel.filteredProcesses) { process in
                                ProcessRowView(
                                    process: process,
                                    isSelected: viewModel.selectedProcessID == process.id,
                                    onSelect: {
                                        viewModel.selectedProcessID = process.id
                                    },
                                    onRevealInFinder: {
                                        viewModel.revealInFinder(process: process)
                                    },
                                    onTerminate: { mode in
                                        viewModel.requestTermination(for: process, mode: mode)
                                    }
                                )
                            }
                        }
                        .padding(.top, ThemeSpacing.xs)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var tableHeader: some View {
        HStack(spacing: ThemeSpacing.sm) {
            sortHeaderButton(for: .name, alignment: .leading)
                .frame(minWidth: 200, maxWidth: .infinity, alignment: .leading)

            sortHeaderButton(for: .cpu, alignment: .trailing)
                .frame(width: 72, alignment: .trailing)

            sortHeaderButton(for: .energy, alignment: .trailing)
                .frame(width: 90, alignment: .trailing)

            sortHeaderButton(for: .memory, alignment: .trailing)
                .frame(width: 84, alignment: .trailing)

            sortHeaderButton(for: .disk, alignment: .trailing)
                .frame(width: 104, alignment: .trailing)

            sortHeaderButton(for: .network, alignment: .trailing)
                .frame(width: 120, alignment: .trailing)

            Text(L10n.text("AKCJE", en: "ACTIONS"))
                .font(ThemeTypography.cardHeader)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)
                .frame(width: 64, alignment: .trailing)
        }
        .padding(.horizontal, ThemeSpacing.sm)
    }

    private func sortHeaderButton(for field: ProcessSortField, alignment: Alignment) -> some View {
        let isActive = viewModel.sortField == field

        return Button {
            viewModel.toggleSort(for: field)
        } label: {
            HStack(spacing: ThemeSpacing.xxs) {
                Text(field.title.uppercased())
                    .font(ThemeTypography.cardHeader)
                    .tracking(0.5)
                    .lineLimit(1)
                    .foregroundStyle(isActive ? ThemeColors.textPrimary : ThemeColors.textSecondary)

                if isActive {
                    Image(systemName: viewModel.sortDirection == .ascending ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ThemeColors.accentPurple)
                }
            }
            .padding(.horizontal, ThemeSpacing.xxs)
            .padding(.vertical, ThemeSpacing.xxs)
            .frame(maxWidth: .infinity, alignment: alignment)
            .contentShape(Rectangle())
        }
        .buttonStyle(CompactInteractiveButtonStyle())
        .accessibilityValue(isActive ? (viewModel.sortDirection == .ascending ? L10n.text("Rosnąco", en: "Ascending") : L10n.text("Malejąco", en: "Descending")) : "")
        .accessibilityHint(L10n.text("Kliknij, aby zmienić sortowanie", en: "Click to change sort order"))
    }

    private var emptyState: some View {
        VStack(spacing: ThemeSpacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(ThemeColors.textTertiary)

            Text(
                viewModel.processes.isEmpty
                    ? L10n.text("Zbieranie listy procesów...", en: "Collecting process list...")
                    : L10n.text("Brak procesów pasujących do filtra", en: "No processes match the current filter")
            )
                .font(ThemeTypography.rowPrimary)
                .foregroundStyle(ThemeColors.textSecondary)

            if !viewModel.searchText.isEmpty || viewModel.filterMode != .all {
                Button(L10n.text("Wyczyść filtry", en: "Clear Filters")) {
                    viewModel.searchText = ""
                    viewModel.filterMode = .all
                }
                .buttonStyle(GamingButtonStyle(variant: .secondary))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(ThemeSpacing.xl)
    }
}
