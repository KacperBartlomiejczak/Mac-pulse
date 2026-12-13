import SwiftUI

public struct JunkCleanerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable private var viewModel: JunkCleanerViewModel

    public init(viewModel: JunkCleanerViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
            headerSection

            if viewModel.isScanning {
                scanningCard
            } else {
                summaryStrip
            }

            if viewModel.hasScanned && !viewModel.isScanning {
                categoryFilterStrip
            }

            if viewModel.permissionDeniedCount > 0 && !viewModel.isScanning {
                permissionWarningBanner
            }

            if let banner = viewModel.statusBannerMessage {
                statusBanner(banner)
            }

            if viewModel.hasScanned && !viewModel.isScanning {
                toolbarSection
            }

            resultsCard
        }
        .padding(ThemeSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(ThemeColors.bgCanvas)
        .preferredColorScheme(AppearanceMode.current.preferredColorScheme)
        .onDisappear {
            viewModel.cancelScan()
        }
        .alert(
            L10n.text("Przenieść zaznaczone elementy do Kosza?", en: "Move selected items to Trash?"),
            isPresented: $viewModel.isCleanupConfirmationPresented
        ) {
            Button(L10n.text("Anuluj", en: "Cancel"), role: .cancel) {
                viewModel.cancelCleanup()
            }
            Button(L10n.text("Przenieś do Kosza", en: "Move to Trash"), role: .destructive) {
                Task {
                    await viewModel.confirmCleanup()
                }
            }
        } message: {
            Text(
                L10n.text(
                    "\(viewModel.selectedItems.count) elementów (\(ByteFormatter.formatBytes(viewModel.selectedTotalBytes))) zostanie przeniesionych do Kosza macOS. Możesz je przywrócić z Kosza przed jego opróżnieniem.",
                    en: "\(viewModel.selectedItems.count) items (\(ByteFormatter.formatBytes(viewModel.selectedTotalBytes))) will be moved to macOS Trash. You can restore them from Trash before emptying it."
                )
            )
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(L10n.text("Czyszczenie", en: "Cleaner"))
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(L10n.text(
                    "Bezpieczne czyszczenie pamięci podręcznej aplikacji, logów, Xcode i menedżerów pakietów",
                    en: "Safe cleanup of app caches, logs, Xcode, and package manager caches"
                ))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            Button {
                if viewModel.isScanning {
                    viewModel.cancelScan()
                } else {
                    viewModel.startScan()
                }
            } label: {
                Label(
                    viewModel.isScanning
                        ? L10n.text("Zatrzymaj", en: "Stop")
                        : (viewModel.hasScanned ? L10n.text("Skanuj ponownie", en: "Scan Again") : L10n.text("Skanuj śmieci", en: "Scan Junk")),
                    systemImage: viewModel.isScanning ? "stop.fill" : "sparkles"
                )
            }
            .buttonStyle(GamingButtonStyle(variant: .primary))
            .disabled(viewModel.isCleaning)
        }
    }

    // MARK: - Scanning Card

    private var scanningCard: some View {
        GlassCard(isHighlighted: true) {
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                HStack(spacing: ThemeSpacing.xs) {
                    ProgressView()
                        .controlSize(.small)
                        .tint(ThemeColors.accentPurple)

                    Text(L10n.text("SKANOWANIE PAMIĘCI PODRĘCZNEJ", en: "SCANNING CACHES"))
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textPrimary)

                    Spacer()

                    Text(viewModel.currentScanLabel)
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                }

                ProgressView()
                    .progressViewStyle(.linear)
                    .tint(ThemeColors.accentPurple)
            }
        }
    }

    // MARK: - Summary Strip

    private var summaryStrip: some View {
        HStack(spacing: ThemeSpacing.md) {
            summaryCard(
                title: L10n.text("ZNALEZIONE ŚMIECI", en: "JUNK FOUND"),
                value: ByteFormatter.formatBytes(viewModel.totalFoundBytes),
                detail: L10n.text(
                    "\(viewModel.items.count) elementów w \(viewModel.scannedLocationsCount) lokalizacjach",
                    en: "\(viewModel.items.count) items across \(viewModel.scannedLocationsCount) locations"
                ),
                accent: ThemeColors.accentPurple,
                isHighlighted: false
            )

            summaryCard(
                title: L10n.text("ZAZNACZONE DO KOSZA", en: "SELECTED FOR TRASH"),
                value: ByteFormatter.formatBytes(viewModel.selectedTotalBytes),
                detail: L10n.text(
                    "\(viewModel.selectedItems.count) wybranych elementów",
                    en: "\(viewModel.selectedItems.count) selected items"
                ),
                accent: ThemeColors.accentCyan,
                isHighlighted: !viewModel.selectedItems.isEmpty
            )

            summaryCard(
                title: L10n.text("ODZYSKANO W SESJI", en: "RECLAIMED THIS SESSION"),
                value: ByteFormatter.formatBytes(viewModel.reclaimedBytesSession),
                detail: L10n.text(
                    "Przeniesiono bezpiecznie do Kosza macOS",
                    en: "Safely moved to macOS Trash"
                ),
                accent: ThemeColors.statusOptimal,
                isHighlighted: false
            )
        }
    }

    private func summaryCard(
        title: String,
        value: String,
        detail: String,
        accent: Color,
        isHighlighted: Bool
    ) -> some View {
        GlassCard(isHighlighted: isHighlighted) {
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

    // MARK: - Category Filter Strip

    private var categoryFilterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: ThemeSpacing.sm) {
                categoryFilterCard(
                    title: L10n.text("Wszystkie", en: "All"),
                    systemImage: "square.grid.2x2",
                    bytes: viewModel.totalFoundBytes,
                    count: viewModel.items.count,
                    isSelected: viewModel.selectedCategoryFilter == nil
                ) {
                    applyCategoryFilter(nil)
                }

                ForEach(JunkCategory.allCases) { category in
                    let count = viewModel.itemCount(for: category)
                    let bytes = viewModel.totalBytes(for: category)
                    categoryFilterCard(
                        title: category.title,
                        systemImage: category.systemImage,
                        bytes: bytes,
                        count: count,
                        isSelected: viewModel.selectedCategoryFilter == category
                    ) {
                        applyCategoryFilter(category)
                    }
                }
            }
        }
    }

    private func categoryFilterCard(
        title: String,
        systemImage: String,
        bytes: UInt64,
        count: Int,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: systemImage)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isSelected ? ThemeColors.accentCyan : ThemeColors.textSecondary)

                    Text(title)
                        .font(ThemeTypography.caption)
                        .fontWeight(isSelected ? .semibold : .regular)
                        .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)
                        .lineLimit(1)
                }

                HStack(spacing: ThemeSpacing.xs) {
                    Text(ByteFormatter.formatBytes(bytes))
                        .font(ThemeTypography.rowPrimary)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)

                    Text("• \(count)")
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textSecondary)
                }
            }
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
        }
        .buttonStyle(
            SelectableCardButtonStyle(
                isSelected: isSelected,
                cornerRadius: ThemeSpacing.controlCornerRadius,
                unselectedBackground: ThemeColors.bgElevated
            )
        )
    }

    private func applyCategoryFilter(_ category: JunkCategory?) {
        if reduceMotion {
            viewModel.selectedCategoryFilter = category
        } else {
            withAnimation(.easeOut(duration: 0.14)) {
                viewModel.selectedCategoryFilter = category
            }
        }
    }

    // MARK: - Banners

    private var permissionWarningBanner: some View {
        HStack(spacing: ThemeSpacing.sm) {
            Image(systemName: "lock.shield.fill")
                .foregroundStyle(ThemeColors.statusElevated)

            Text(L10n.text(
                "Pominięto \(viewModel.permissionDeniedCount) chronionych lokalizacji. Przyznaj Pełny dostęp do dysku, aby sprawdzić wszystkie katalogi.",
                en: "Skipped \(viewModel.permissionDeniedCount) protected locations. Grant Full Disk Access to scan all directories."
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

    // MARK: - Toolbar

    private var toolbarSection: some View {
        HStack(spacing: ThemeSpacing.md) {
            HStack(spacing: ThemeSpacing.xs) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ThemeColors.textTertiary)

                TextField(
                    L10n.text("Szukaj po nazwie lub ścieżce...", en: "Search by name or path..."),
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
            .frame(maxWidth: 300)

            Button {
                viewModel.selectAllSafe()
            } label: {
                Text(L10n.text("Zaznacz bezpieczne", en: "Select Safe"))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .padding(.horizontal, ThemeSpacing.sm)
                    .padding(.vertical, ThemeSpacing.xs)
            }
            .buttonStyle(CompactInteractiveButtonStyle(showsIdleBackground: true))
            .disabled(viewModel.items.isEmpty || viewModel.isCleaning)

            Button {
                viewModel.deselectAll()
            } label: {
                Text(L10n.text("Odznacz", en: "Clear"))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .padding(.horizontal, ThemeSpacing.sm)
                    .padding(.vertical, ThemeSpacing.xs)
            }
            .buttonStyle(CompactInteractiveButtonStyle(showsIdleBackground: true))
            .disabled(viewModel.selectedItemIDs.isEmpty || viewModel.isCleaning)

            Spacer()

            Button {
                viewModel.requestCleanup()
            } label: {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: "trash")
                    Text(
                        viewModel.selectedTotalBytes > 0
                            ? L10n.text(
                                "Wyczyść (\(ByteFormatter.formatBytes(viewModel.selectedTotalBytes)))",
                                en: "Clean (\(ByteFormatter.formatBytes(viewModel.selectedTotalBytes)))"
                            )
                            : L10n.text("Wyczyść zaznaczone", en: "Clean Selected")
                    )
                    .monospacedDigit()
                }
            }
            .buttonStyle(GamingButtonStyle(variant: .destructive))
            .disabled(viewModel.selectedItems.isEmpty || viewModel.isScanning || viewModel.isCleaning)
        }
    }

    // MARK: - Results Card

    private var resultsCard: some View {
        GlassCard {
            VStack(spacing: 0) {
                tableHeader
                    .padding(.bottom, ThemeSpacing.xs)

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                if viewModel.filteredItems.isEmpty {
                    emptyState
                } else {
                    let maxBytes = viewModel.filteredItems.map(\.sizeBytes).max() ?? 0
                    ScrollView {
                        LazyVStack(spacing: ThemeSpacing.xxs) {
                            ForEach(viewModel.filteredItems) { item in
                                JunkItemRowView(
                                    item: item,
                                    maxSizeBytes: maxBytes,
                                    isSelected: viewModel.selectedItemIDs.contains(item.id),
                                    onToggleSelection: {
                                        viewModel.toggleItemSelection(item.id)
                                    },
                                    onRevealInFinder: {
                                        viewModel.revealInFinder(item: item)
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
            Color.clear
                .frame(width: 20, height: 1)

            Text(L10n.text("ELEMENT", en: "ITEM"))
                .font(ThemeTypography.cardHeader)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)
                .frame(minWidth: 240, maxWidth: .infinity, alignment: .leading)

            Text(L10n.text("UDZIAŁ", en: "SHARE"))
                .font(ThemeTypography.cardHeader)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)
                .frame(width: 112, alignment: .leading)

            Text(L10n.text("ROZMIAR", en: "SIZE"))
                .font(ThemeTypography.cardHeader)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)
                .frame(width: 92, alignment: .trailing)

            Text(L10n.text("AKCJA", en: "ACTION"))
                .font(ThemeTypography.cardHeader)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)
                .lineLimit(1)
                .frame(width: 60, alignment: .trailing)
        }
        .padding(.horizontal, ThemeSpacing.sm)
    }

    private var emptyState: some View {
        VStack(spacing: ThemeSpacing.sm) {
            Image(systemName: viewModel.hasScanned ? "checkmark.seal.fill" : "sparkles")
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(viewModel.hasScanned ? ThemeColors.statusOptimal : ThemeColors.accentPurple)

            if viewModel.isScanning {
                Text(L10n.text("Analizowanie katalogów cache i logów…", en: "Analyzing cache and log directories…"))
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textSecondary)
            } else if !viewModel.hasScanned {
                Text(L10n.text("Gotowy do bezpiecznego skanowania", en: "Ready for Safe Scan"))
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(L10n.text(
                    "Sprawdzimy cache aplikacji, logi, Xcode DerivedData, Homebrew/npm oraz stare instalatory. Wszystkie usuwane pliki trafią bezpiecznie do Kosza.",
                    en: "We will check app caches, logs, Xcode DerivedData, Homebrew/npm, and old installers. All removed files are safely moved to Trash."
                ))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 460)

                Button {
                    viewModel.startScan()
                } label: {
                    Label(L10n.text("Skanuj śmieci", en: "Scan Junk"), systemImage: "sparkles")
                }
                .buttonStyle(GamingButtonStyle(variant: .primary))
                .padding(.top, ThemeSpacing.xs)
            } else {
                Text(L10n.text("Brak elementów w tej kategorii", en: "No items in this category"))
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textSecondary)

                if viewModel.selectedCategoryFilter != nil || !viewModel.searchText.isEmpty {
                    Button(L10n.text("Pokaż wszystkie kategorie", en: "Show All Categories")) {
                        viewModel.selectedCategoryFilter = nil
                        viewModel.searchText = ""
                    }
                    .buttonStyle(GamingButtonStyle(variant: .secondary))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(ThemeSpacing.xl)
    }
}
