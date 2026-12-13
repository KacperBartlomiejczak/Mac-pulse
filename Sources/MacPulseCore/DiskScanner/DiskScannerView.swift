import SwiftUI

public struct DiskScannerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable private var viewModel: DiskScannerViewModel

    public init(viewModel: DiskScannerViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
            headerSection
            locationControlCard

            if viewModel.isScanning {
                scanningProgressCard
            } else if viewModel.hasScanned {
                summaryStrip
            }

            if viewModel.progress.permissionDeniedCount > 0 && !viewModel.isScanning {
                permissionWarningBanner
            }

            if let banner = viewModel.statusBannerMessage {
                statusBanner(banner)
            }

            toolbarSection
            if viewModel.viewMode == .treemap {
                DiskTreemapView(viewModel: viewModel)
            } else {
                resultsTableCard
            }
        }
        .padding(ThemeSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(ThemeColors.bgCanvas)
        .preferredColorScheme(AppearanceMode.current.preferredColorScheme)
        .onDisappear {
            viewModel.cancelScan()
        }
        .alert(
            L10n.text("Przenieść do Kosza?", en: "Move to Trash?"),
            isPresented: Binding(
                get: { viewModel.pendingTrashEntry != nil },
                set: { isPresented in
                    if !isPresented {
                        viewModel.cancelMoveToTrash()
                    }
                }
            ),
            presenting: viewModel.pendingTrashEntry
        ) { _ in
            Button(L10n.text("Anuluj", en: "Cancel"), role: .cancel) {
                viewModel.cancelMoveToTrash()
            }
            Button(L10n.text("Przenieś do Kosza", en: "Move to Trash"), role: .destructive) {
                Task {
                    await viewModel.confirmMoveToTrash()
                }
            }
        } message: { entry in
            Text(L10n.text(
                "Element „\(entry.name)” (\(ByteFormatter.formatBytes(entry.sizeBytes))) zostanie przeniesiony do Kosza macOS. Możesz go później przywrócić z Kosza.",
                en: "“\(entry.name)” (\(ByteFormatter.formatBytes(entry.sizeBytes))) will be moved to the macOS Trash. You can restore it later from Trash."
            ))
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(L10n.text("Skaner dysku", en: "Disk Scanner"))
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(L10n.text(
                    "Wyszukiwanie największych plików i folderów zajmujących miejsce na MacBooku",
                    en: "Find the largest files and folders taking up space on your Mac"
                ))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            if viewModel.reclaimedBytesSession > 0 {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(ThemeColors.statusOptimal)
                    Text(L10n.text(
                        "Odzyskano \(ByteFormatter.formatBytes(viewModel.reclaimedBytesSession))",
                        en: "Reclaimed \(ByteFormatter.formatBytes(viewModel.reclaimedBytesSession))"
                    ))
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                }
                .padding(.horizontal, ThemeSpacing.sm)
                .padding(.vertical, ThemeSpacing.xs)
                .background(
                    Capsule()
                        .fill(ThemeColors.bgElevated)
                        .overlay(Capsule().strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
                )
            }

            Button {
                if viewModel.isScanning {
                    viewModel.cancelScan()
                } else {
                    viewModel.startScan()
                }
            } label: {
                Label(
                    viewModel.isScanning ? L10n.text("Zatrzymaj", en: "Stop") : L10n.text("Skanuj", en: "Scan"),
                    systemImage: viewModel.isScanning ? "stop.fill" : "magnifyingglass"
                )
            }
            .buttonStyle(GamingButtonStyle(variant: .primary))
        }
    }

    // MARK: - Location & Threshold Control Card

    private var locationControlCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                HStack(spacing: ThemeSpacing.sm) {
                    HStack(spacing: ThemeSpacing.xxs) {
                        ForEach(DiskScanLocationPreset.allCases) { preset in
                            presetPill(for: preset)
                        }
                    }

                    Spacer()

                    Button {
                        viewModel.chooseDirectory()
                    } label: {
                        Label(L10n.text("Wybierz folder…", en: "Choose Folder…"), systemImage: "folder.badge.plus")
                    }
                    .buttonStyle(GamingButtonStyle(variant: .secondary))
                    .disabled(viewModel.isScanning)
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                HStack(spacing: ThemeSpacing.md) {
                    HStack(spacing: ThemeSpacing.xs) {
                        Image(systemName: "folder.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ThemeColors.accentPurple)

                        Text(viewModel.selectedDirectoryURL.path)
                            .font(ThemeTypography.caption)
                            .foregroundStyle(ThemeColors.textSecondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }

                    Spacer()

                    HStack(spacing: ThemeSpacing.xs) {
                        Text(L10n.text("PRÓG:", en: "MIN SIZE:"))
                            .font(ThemeTypography.micro)
                            .tracking(0.5)
                            .foregroundStyle(ThemeColors.textTertiary)

                        HStack(spacing: ThemeSpacing.xxs) {
                            ForEach(DiskScanSizeThreshold.allCases) { threshold in
                                thresholdPill(for: threshold)
                            }
                        }
                        .padding(ThemeSpacing.xxs)
                        .background {
                            let shape = RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                            shape
                                .fill(ThemeColors.bgCanvas.opacity(0.6))
                                .overlay(shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
                        }
                    }
                }
            }
        }
    }

    private func presetPill(for preset: DiskScanLocationPreset) -> some View {
        let isSelected = viewModel.selectedDirectoryURL.path == preset.url.standardizedFileURL.path

        return Button {
            if reduceMotion {
                viewModel.selectDirectory(preset.url)
            } else {
                withAnimation(.easeOut(duration: 0.14)) {
                    viewModel.selectDirectory(preset.url)
                }
            }
        } label: {
            HStack(spacing: ThemeSpacing.xxs) {
                Image(systemName: preset.systemImage)
                    .font(.system(size: 11, weight: .semibold))
                Text(preset.title)
                    .font(ThemeTypography.caption)
                    .fontWeight(isSelected ? .semibold : .regular)
            }
            .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
        }
        .buttonStyle(CompactInteractiveButtonStyle(isSelected: isSelected, showsIdleBackground: true))
        .disabled(viewModel.isScanning)
    }

    private func thresholdPill(for threshold: DiskScanSizeThreshold) -> some View {
        let isSelected = viewModel.sizeThreshold == threshold

        return Button {
            if reduceMotion {
                viewModel.sizeThreshold = threshold
            } else {
                withAnimation(.easeOut(duration: 0.14)) {
                    viewModel.sizeThreshold = threshold
                }
            }
        } label: {
            Text(threshold.title)
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)
                .padding(.horizontal, ThemeSpacing.xs)
                .padding(.vertical, ThemeSpacing.xxs)
        }
        .buttonStyle(CompactInteractiveButtonStyle(isSelected: isSelected))
        .disabled(viewModel.isScanning)
    }

    // MARK: - Scanning Progress Card

    private var scanningProgressCard: some View {
        GlassCard(isHighlighted: true) {
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                HStack {
                    HStack(spacing: ThemeSpacing.xs) {
                        ProgressView()
                            .controlSize(.small)
                            .tint(ThemeColors.accentPurple)

                        Text(L10n.text("SKANOWANIE W TOKU", en: "SCANNING IN PROGRESS"))
                            .font(ThemeTypography.cardHeader)
                            .tracking(0.5)
                            .foregroundStyle(ThemeColors.textPrimary)
                    }

                    Spacer()

                    Text(L10n.text(
                        "\(viewModel.progress.scannedFilesCount) plików • \(ByteFormatter.formatBytes(viewModel.progress.totalScannedBytes))",
                        en: "\(viewModel.progress.scannedFilesCount) files • \(ByteFormatter.formatBytes(viewModel.progress.totalScannedBytes))"
                    ))
                        .font(ThemeTypography.rowValue)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                }

                scanningProgressBar

                Text(viewModel.progress.currentPath)
                    .font(ThemeTypography.micro)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
    }

    private var scanningProgressBar: some View {
        let pulseProgress: Double = {
            let count = viewModel.progress.scannedFilesCount
            guard count > 0 else { return 0.15 }
            return 0.15 + 0.85 * (1.0 - exp(-Double(count) / 12_000.0))
        }()
        return GradientProgressBar(progress: pulseProgress, height: 8)
    }

    // MARK: - Summary Strip

    private var summaryStrip: some View {
        HStack(spacing: ThemeSpacing.md) {
            summaryCard(
                title: viewModel.itemKind == .file
                    ? L10n.text("ZNALEZIONE PLIKI", en: "FOUND FILES")
                    : L10n.text("ZNALEZIONE FOLDERY", en: "FOUND FOLDERS"),
                value: ByteFormatter.formatBytes(viewModel.totalFilteredBytes),
                detail: L10n.text(
                    "\(viewModel.filteredItems.count) elementów spełnia próg \(viewModel.sizeThreshold.title)",
                    en: "\(viewModel.filteredItems.count) items match threshold \(viewModel.sizeThreshold.title)"
                ),
                accent: ThemeColors.accentPurple
            )

            summaryCard(
                title: L10n.text("PRZESKANOWANO", en: "SCANNED"),
                value: ByteFormatter.formatBytes(viewModel.progress.totalScannedBytes),
                detail: L10n.text(
                    "\(viewModel.progress.scannedFilesCount) plików w \(viewModel.progress.scannedDirectoriesCount) folderach",
                    en: "\(viewModel.progress.scannedFilesCount) files in \(viewModel.progress.scannedDirectoriesCount) folders"
                ),
                accent: ThemeColors.accentBlue
            )

            summaryCard(
                title: L10n.text("NAJWIĘKSZY ELEMENT", en: "LARGEST ITEM"),
                value: viewModel.largestItem.map { ByteFormatter.formatBytes($0.sizeBytes) } ?? "0 B",
                detail: viewModel.largestItem?.name ?? L10n.text("Brak wyników", en: "No results"),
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

    // MARK: - Banners

    private var permissionWarningBanner: some View {
        HStack(spacing: ThemeSpacing.sm) {
            Image(systemName: "lock.shield.fill")
                .foregroundStyle(ThemeColors.statusElevated)

            Text(L10n.text(
                "Pominięto \(viewModel.progress.permissionDeniedCount) chronionych lokalizacji (brak uprawnień). Przyznaj Pełny dostęp do dysku, aby skanować wszystkie katalogi.",
                en: "Skipped \(viewModel.progress.permissionDeniedCount) protected locations (permission denied). Grant Full Disk Access to scan all directories."
            ))
                .font(ThemeTypography.caption)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textPrimary)

            Spacer()

            Button(L10n.text("Ustawienia prywatności", en: "Privacy Settings")) {
                viewModel.openFullDiskAccessSettings()
            }
            .buttonStyle(GamingButtonStyle(variant: .secondary))
        }
        .padding(.horizontal, ThemeSpacing.md)
        .padding(.vertical, ThemeSpacing.xs)
        .background {
            let shape = RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
            shape
                .fill(ThemeColors.bgElevated)
                .overlay(shape.strokeBorder(ThemeColors.statusElevated.opacity(0.45), lineWidth: 1))
        }
    }

    private func statusBanner(_ message: String) -> some View {
        HStack(spacing: ThemeSpacing.sm) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(ThemeColors.accentCyan)

            Text(message)
                .font(ThemeTypography.caption)
                .monospacedDigit()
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

    // MARK: - Toolbar (Search + Mode + Category Filters)

    private var toolbarSection: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
            HStack(spacing: ThemeSpacing.md) {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(ThemeColors.textTertiary)

                    TextField(
                        L10n.text("Szukaj po nazwie lub ścieżce pliku...", en: "Search by file name or path..."),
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
                        }
                        .buttonStyle(.plain)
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
                .frame(maxWidth: 320)

                HStack(spacing: ThemeSpacing.xxs) {
                    ForEach(DiskScanViewMode.allCases) { mode in
                        viewModePill(for: mode)
                    }
                }
                .padding(ThemeSpacing.xxs)
                .background {
                    let shape = RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                    shape
                        .fill(ThemeColors.bgElevated)
                        .overlay(shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
                }

                if viewModel.viewMode == .list {
                    HStack(spacing: ThemeSpacing.xxs) {
                        ForEach(DiskScanItemKind.allCases) { kind in
                            kindPill(for: kind)
                        }
                    }
                    .padding(ThemeSpacing.xxs)
                    .background {
                        let shape = RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                        shape
                            .fill(ThemeColors.bgElevated)
                            .overlay(shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
                    }
                }

                Spacer()

                let resultCount = viewModel.viewMode == .treemap
                    ? viewModel.treemapDisplayChildren.count
                    : viewModel.filteredItems.count
                Text(L10n.text("\(resultCount) wyników", en: "\(resultCount) results"))
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
            }

            if viewModel.viewMode == .list && viewModel.itemKind == .file {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: ThemeSpacing.xxs) {
                        ForEach(DiskFileCategory.allCases) { category in
                            categoryPill(for: category)
                        }
                    }
                }
            }
        }
    }

    private func viewModePill(for mode: DiskScanViewMode) -> some View {
        let isSelected = viewModel.viewMode == mode

        return Button {
            if reduceMotion {
                viewModel.viewMode = mode
            } else {
                withAnimation(.easeOut(duration: 0.14)) {
                    viewModel.viewMode = mode
                }
            }
        } label: {
            HStack(spacing: ThemeSpacing.xxs) {
                Image(systemName: mode.systemImage)
                    .font(.system(size: 11, weight: .semibold))
                Text(mode.title)
                    .font(ThemeTypography.caption)
                    .fontWeight(isSelected ? .semibold : .regular)
            }
            .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xxs)
        }
        .buttonStyle(CompactInteractiveButtonStyle(isSelected: isSelected))
    }

    private func kindPill(for kind: DiskScanItemKind) -> some View {
        let isSelected = viewModel.itemKind == kind

        return Button {
            if reduceMotion {
                viewModel.itemKind = kind
            } else {
                withAnimation(.easeOut(duration: 0.14)) {
                    viewModel.itemKind = kind
                }
            }
        } label: {
            HStack(spacing: ThemeSpacing.xxs) {
                Image(systemName: kind.systemImage)
                    .font(.system(size: 11, weight: .semibold))
                Text(kind.title)
                    .font(ThemeTypography.caption)
                    .fontWeight(isSelected ? .semibold : .regular)
            }
            .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xxs)
        }
        .buttonStyle(CompactInteractiveButtonStyle(isSelected: isSelected))
    }

    private func categoryPill(for category: DiskFileCategory) -> some View {
        let isSelected = viewModel.selectedCategory == category

        return Button {
            if reduceMotion {
                viewModel.selectedCategory = category
            } else {
                withAnimation(.easeOut(duration: 0.14)) {
                    viewModel.selectedCategory = category
                }
            }
        } label: {
            HStack(spacing: ThemeSpacing.xxs) {
                Image(systemName: category.systemImage)
                    .font(.system(size: 11, weight: .medium))
                Text(category.title)
                    .font(ThemeTypography.micro)
                    .fontWeight(isSelected ? .semibold : .regular)
            }
            .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xxs)
        }
        .buttonStyle(CompactInteractiveButtonStyle(isSelected: isSelected, showsIdleBackground: true))
    }

    // MARK: - Results Table Card

    private var resultsTableCard: some View {
        GlassCard {
            VStack(spacing: 0) {
                tableHeader
                    .padding(.bottom, ThemeSpacing.xs)

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                if viewModel.filteredItems.isEmpty {
                    emptyState
                } else {
                    let maxBytes = viewModel.largestItemSize
                    ScrollView {
                        LazyVStack(spacing: ThemeSpacing.xxs) {
                            ForEach(viewModel.filteredItems) { entry in
                                DiskScanRowView(
                                    entry: entry,
                                    maxSizeBytes: maxBytes,
                                    isSelected: viewModel.selectedEntryID == entry.id,
                                    onSelect: {
                                        viewModel.selectedEntryID = entry.id
                                    },
                                    onQuickLook: {
                                        viewModel.quickLook(entry: entry)
                                    },
                                    onRevealInFinder: {
                                        viewModel.revealInFinder(entry: entry)
                                    },
                                    onMoveToTrash: {
                                        viewModel.requestMoveToTrash(entry: entry)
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
                .frame(minWidth: 240, maxWidth: .infinity, alignment: .leading)

            Text(L10n.text("UDZIAŁ", en: "SHARE"))
                .font(ThemeTypography.cardHeader)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)
                .frame(width: 120, alignment: .leading)

            sortHeaderButton(for: .size, alignment: .trailing)
                .frame(width: 92, alignment: .trailing)

            sortHeaderButton(for: .modifiedDate, alignment: .trailing)
                .frame(width: 100, alignment: .trailing)

            Text(L10n.text("AKCJE", en: "ACTIONS"))
                .font(ThemeTypography.cardHeader)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)
                .frame(width: 88, alignment: .trailing)
        }
        .padding(.horizontal, ThemeSpacing.sm)
    }

    private func sortHeaderButton(for field: DiskScanSortField, alignment: Alignment) -> some View {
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
            Image(systemName: viewModel.hasScanned ? "checkmark.circle" : "internaldrive")
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(viewModel.hasScanned ? ThemeColors.statusOptimal : ThemeColors.accentPurple)

            if viewModel.isScanning {
                Text(L10n.text("Przeszukiwanie katalogu…", en: "Scanning directory…"))
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textSecondary)
            } else if !viewModel.hasScanned {
                Text(L10n.text("Gotowy do skanowania", en: "Ready to Scan"))
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(L10n.text(
                    "Wybierz katalog powyżej i kliknij „Skanuj”, aby znaleźć największe pliki oraz foldery.",
                    en: "Choose a folder above and click “Scan” to find the largest files and folders."
                ))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 420)

                Button {
                    viewModel.startScan()
                } label: {
                    Label(L10n.text("Rozpocznij skanowanie", en: "Start Scan"), systemImage: "magnifyingglass")
                }
                .buttonStyle(GamingButtonStyle(variant: .primary))
                .padding(.top, ThemeSpacing.xs)
            } else {
                Text(L10n.text("Brak elementów spełniających wybrane kryteria", en: "No items match the current filters"))
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textSecondary)

                if !viewModel.searchText.isEmpty || viewModel.selectedCategory != .all {
                    Button(L10n.text("Wyczyść filtry", en: "Clear Filters")) {
                        viewModel.searchText = ""
                        viewModel.selectedCategory = .all
                    }
                    .buttonStyle(GamingButtonStyle(variant: .secondary))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(ThemeSpacing.xl)
    }
}
