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
        .preferredColorScheme(.dark)
        .task {
            viewModel.startMonitoring()
        }
        .onDisappear {
            viewModel.stopMonitoring()
        }
        .alert(
            viewModel.pendingTermination?.mode.title ?? "Zakończ proces",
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
            Button("Anuluj", role: .cancel) {
                viewModel.cancelTermination()
            }
            Button(request.mode.title, role: .destructive) {
                Task {
                    await viewModel.confirmTermination()
                }
            }
        } message: { request in
            if request.mode == .force {
                Text("Czy na pewno chcesz wymusić zakończenie „\(request.process.name)” (PID \(request.process.pid))? Niezapisane dane mogą zostać utracone.")
            } else {
                Text("Czy na pewno chcesz zakończyć „\(request.process.name)” (PID \(request.process.pid))?")
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text("Procesy")
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text("Szczegółowe zużycie CPU, RAM, Dysku I/O i Sieci per aplikacja i proces")
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            HStack(spacing: ThemeSpacing.xs) {
                Circle()
                    .fill(viewModel.isMonitoring ? ThemeColors.statusOptimal : ThemeColors.textTertiary)
                    .frame(width: 8, height: 8)
                Text(viewModel.isMonitoring ? "Na żywo • 2 s" : "Wstrzymano")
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
                    viewModel.isMonitoring ? "Pauza" : "Wznów",
                    systemImage: viewModel.isMonitoring ? "pause.fill" : "play.fill"
                )
            }
            .buttonStyle(GamingButtonStyle(variant: .primary))
        }
    }

    // MARK: - Summary Strip

    private var summaryStrip: some View {
        HStack(spacing: ThemeSpacing.md) {
            summaryCard(
                title: "AKTYWNE PROCESY",
                value: "\(viewModel.processCount)",
                detail: "\(viewModel.applicationCount) aplikacji",
                accent: ThemeColors.accentBlue
            )

            summaryCard(
                title: "NAJWYŻSZE CPU",
                value: viewModel.topCPUProcess.map { ByteFormatter.formatUnclampedPercent($0.cpuPercent) } ?? "0.0%",
                detail: viewModel.topCPUProcess?.name ?? "Brak danych",
                accent: ThemeColors.accentPurple
            )

            summaryCard(
                title: "NAJWIĘKSZY RAM",
                value: viewModel.topMemoryProcess.map { ByteFormatter.formatBytes($0.memoryBytes) } ?? "0 B",
                detail: viewModel.topMemoryProcess?.name ?? "Brak danych",
                accent: ThemeColors.accentCyan
            )
        }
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

                TextField("Szukaj aplikacji, PID lub ścieżki...", text: $viewModel.searchText)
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
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Wyczyść wyszukiwanie")
                    .help("Wyczyść wyszukiwanie")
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

            Text("\(viewModel.filteredProcesses.count) wyników")
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textSecondary)
        }
    }

    private func filterPill(for mode: ProcessFilterMode) -> some View {
        let isSelected = viewModel.filterMode == mode
        let shape = RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)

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
                .background {
                    if isSelected {
                        shape
                            .fill(ThemeColors.brandGradient.opacity(0.28))
                            .overlay(shape.strokeBorder(ThemeColors.borderAccent, lineWidth: 1))
                    }
                }
        }
        .buttonStyle(.plain)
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
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Zamknij komunikat")
            .help("Zamknij")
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

                if viewModel.filteredProcesses.isEmpty {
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
                .frame(minWidth: 220, maxWidth: .infinity, alignment: .leading)

            sortHeaderButton(for: .cpu, alignment: .trailing)
                .frame(width: 80, alignment: .trailing)

            sortHeaderButton(for: .memory, alignment: .trailing)
                .frame(width: 88, alignment: .trailing)

            sortHeaderButton(for: .disk, alignment: .trailing)
                .frame(width: 112, alignment: .trailing)

            sortHeaderButton(for: .network, alignment: .trailing)
                .frame(width: 128, alignment: .trailing)

            Text("AKCJE")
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
                    .foregroundStyle(isActive ? ThemeColors.textPrimary : ThemeColors.textSecondary)

                if isActive {
                    Image(systemName: viewModel.sortDirection == .ascending ? "chevron.up" : "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(ThemeColors.accentPurple)
                }
            }
            .frame(maxWidth: .infinity, alignment: alignment)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var emptyState: some View {
        VStack(spacing: ThemeSpacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(ThemeColors.textTertiary)

            Text(viewModel.processes.isEmpty ? "Zbieranie listy procesów..." : "Brak procesów pasujących do filtra")
                .font(ThemeTypography.rowPrimary)
                .foregroundStyle(ThemeColors.textSecondary)

            if !viewModel.searchText.isEmpty || viewModel.filterMode != .all {
                Button("Wyczyść filtry") {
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
