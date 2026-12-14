import SwiftUI

public struct StartupManagerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable private var viewModel: StartupManagerViewModel

    public init(viewModel: StartupManagerViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
            headerSection
            summaryStrip
            categoryFilterStrip

            if let banner = viewModel.statusBannerMessage {
                statusBanner(banner)
            }

            toolbarSection
            itemsListCard
        }
        .padding(ThemeSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(ThemeColors.bgCanvas)
        .preferredColorScheme(AppearanceMode.current.preferredColorScheme)
        .task {
            await viewModel.loadIfNeeded()
        }
        .alert(
            L10n.text("Przenieść plik agenta do Kosza?", en: "Move agent plist to Trash?"),
            isPresented: Binding(
                get: { viewModel.itemPendingTrash != nil },
                set: { presented in
                    if !presented {
                        viewModel.cancelMoveToTrash()
                    }
                }
            ),
            presenting: viewModel.itemPendingTrash
        ) { _ in
            Button(L10n.text("Anuluj", en: "Cancel"), role: .cancel) {
                viewModel.cancelMoveToTrash()
            }
            Button(L10n.text("Przenieś do Kosza", en: "Move to Trash"), role: .destructive) {
                Task {
                    await viewModel.confirmMoveToTrash()
                }
            }
        } message: { item in
            Text(
                L10n.text(
                    "Agent „\(item.displayName)” (\(item.label)) zostanie wyłączony, a jego plik .plist przeniesiony bezpiecznie do Kosza macOS.",
                    en: "Agent \"\(item.displayName)\" (\(item.label)) will be disabled and its .plist file safely moved to macOS Trash."
                )
            )
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(L10n.text("Autostart", en: "Startup"))
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(L10n.text(
                    "Aplikacje logowania oraz agenty uruchamiane przy starcie macOS",
                    en: "Login Items, LaunchAgents, and Daemons launched at macOS startup"
                ))
                .font(ThemeTypography.caption)
                .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            Button {
                viewModel.openLoginItemsSettings()
            } label: {
                Label(
                    L10n.text("Ustawienia systemowe", en: "System Settings"),
                    systemImage: "gearshape"
                )
            }
            .buttonStyle(GamingButtonStyle(variant: .secondary))

            Button {
                Task {
                    await viewModel.refresh()
                }
            } label: {
                Label(
                    viewModel.isLoading
                        ? L10n.text("Skanowanie…", en: "Scanning…")
                        : L10n.text("Odśwież", en: "Refresh"),
                    systemImage: "arrow.clockwise"
                )
            }
            .buttonStyle(GamingButtonStyle(variant: .primary))
            .disabled(viewModel.isLoading)
        }
    }

    // MARK: - Summary Strip

    private var summaryStrip: some View {
        HStack(spacing: ThemeSpacing.md) {
            summaryCard(
                title: L10n.text("ELEMENTY AUTOSTARTU", en: "STARTUP ITEMS"),
                value: "\(viewModel.totalCount)",
                detail: L10n.text(
                    "\(viewModel.enabledCount) włączonych przy starcie",
                    en: "\(viewModel.enabledCount) enabled at startup"
                ),
                accent: ThemeColors.accentPurple,
                isHighlighted: false
            )

            summaryCard(
                title: L10n.text("AKTYWNE TERAZ", en: "RUNNING NOW"),
                value: "\(viewModel.runningCount)",
                detail: L10n.text(
                    "Procesy z aktywnym identyfikatorem PID",
                    en: "Processes with an active PID"
                ),
                accent: ThemeColors.statusOptimal,
                isHighlighted: false
            )

            summaryCard(
                title: L10n.text("MOJE AGENTY", en: "USER AGENTS"),
                value: "\(viewModel.manageableCount)",
                detail: L10n.text(
                    "Możesz przełączać bez hasła administratora",
                    en: "Toggleable without administrator password"
                ),
                accent: ThemeColors.accentCyan,
                isHighlighted: viewModel.manageableCount > 0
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
                    count: viewModel.totalCount,
                    isSelected: viewModel.selectedCategoryFilter == nil
                ) {
                    applyCategoryFilter(nil)
                }

                ForEach(StartupItemCategory.allCases) { category in
                    categoryFilterCard(
                        title: category.title,
                        systemImage: category.systemImage,
                        count: viewModel.itemCount(for: category),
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
        count: Int,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: ThemeSpacing.xs) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)

                Text(title)
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)

                Text("\(count)")
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textTertiary)
                    .padding(.horizontal, ThemeSpacing.xs)
                    .padding(.vertical, 2)
                    .background(ThemeColors.bgElevated, in: .capsule)
            }
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
        }
        .buttonStyle(SelectableCardButtonStyle(isSelected: isSelected))
    }

    // MARK: - Status Banner

    private func statusBanner(_ message: String) -> some View {
        HStack(spacing: ThemeSpacing.sm) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 14, weight: .semibold))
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
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(CompactInteractiveButtonStyle())
            .accessibilityLabel(L10n.text("Zamknij komunikat", en: "Dismiss message"))
        }
        .padding(.horizontal, ThemeSpacing.md)
        .padding(.vertical, ThemeSpacing.sm)
        .background {
            let shape = RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
            shape
                .fill(ThemeColors.bgElevated)
                .overlay(shape.strokeBorder(ThemeColors.borderAccent, lineWidth: 1))
        }
    }

    // MARK: - Toolbar

    private var toolbarSection: some View {
        HStack(spacing: ThemeSpacing.sm) {
            HStack(spacing: ThemeSpacing.xs) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(ThemeColors.textTertiary)

                TextField(
                    L10n.text("Szukaj po nazwie, identyfikatorze lub ścieżce…", en: "Search by name, label, or path…"),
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
                            .font(.system(size: 12))
                            .foregroundStyle(ThemeColors.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L10n.text("Wyczyść wyszukiwanie", en: "Clear search"))
                }
            }
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
            .background {
                let shape = RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                shape
                    .fill(ThemeColors.bgElevated)
                    .overlay(shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
            }

            Button {
                if reduceMotion {
                    viewModel.showOnlyEnabled.toggle()
                } else {
                    withAnimation(.easeOut(duration: 0.15)) {
                        viewModel.showOnlyEnabled.toggle()
                    }
                }
            } label: {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: viewModel.showOnlyEnabled ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(viewModel.showOnlyEnabled ? ThemeColors.accentCyan : ThemeColors.textSecondary)

                    Text(L10n.text("Tylko włączone", en: "Enabled only"))
                        .font(ThemeTypography.caption)
                        .foregroundStyle(viewModel.showOnlyEnabled ? ThemeColors.textPrimary : ThemeColors.textSecondary)
                }
                .padding(.horizontal, ThemeSpacing.sm)
                .padding(.vertical, ThemeSpacing.xs)
            }
            .buttonStyle(
                CompactInteractiveButtonStyle(
                    isSelected: viewModel.showOnlyEnabled,
                    showsIdleBackground: true
                )
            )
        }
    }

    // MARK: - Items List

    private var itemsListCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                HStack {
                    Text(L10n.text("ELEMENTY URUCHAMIANE PRZY STARCIE", en: "ITEMS LAUNCHED AT STARTUP"))
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textSecondary)

                    Spacer()

                    Text(
                        L10n.text(
                            "\(viewModel.filteredItems.count) z \(viewModel.totalCount)",
                            en: "\(viewModel.filteredItems.count) of \(viewModel.totalCount)"
                        )
                    )
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textTertiary)
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                if viewModel.isLoading && !viewModel.hasLoaded {
                    loadingState
                } else if viewModel.filteredItems.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: ThemeSpacing.xxs) {
                            ForEach(viewModel.filteredItems) { item in
                                StartupItemRowView(
                                    item: item,
                                    isBusy: viewModel.isItemBusy(item.id),
                                    onToggleEnabled: { enabled in
                                        Task {
                                            await viewModel.setEnabled(enabled, for: item)
                                        }
                                    },
                                    onRevealInFinder: {
                                        viewModel.revealInFinder(item)
                                    },
                                    onRequestTrash: {
                                        viewModel.requestMoveToTrash(item)
                                    },
                                    onOpenSystemSettings: {
                                        viewModel.openLoginItemsSettings()
                                    }
                                )
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private var loadingState: some View {
        VStack(spacing: ThemeSpacing.sm) {
            ProgressView()
                .controlSize(.regular)
                .tint(ThemeColors.accentPurple)

            Text(L10n.text("Wczytywanie listy autostartu…", en: "Loading startup items…"))
                .font(ThemeTypography.caption)
                .foregroundStyle(ThemeColors.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyState: some View {
        VStack(spacing: ThemeSpacing.xs) {
            Image(systemName: "power.circle")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(ThemeColors.textTertiary)

            Text(
                viewModel.items.isEmpty
                    ? L10n.text("Nie znaleziono elementów autostartu", en: "No startup items found")
                    : L10n.text("Brak wyników dla aktywnych filtrów", en: "No items match the current filters")
            )
            .font(ThemeTypography.rowPrimary)
            .foregroundStyle(ThemeColors.textPrimary)

            Text(
                viewModel.items.isEmpty
                    ? L10n.text(
                        "Twój Mac nie ma dodatkowych agentów w ~/Library/LaunchAgents ani /Library/LaunchAgents.",
                        en: "Your Mac has no additional agents in ~/Library/LaunchAgents or /Library/LaunchAgents."
                    )
                    : L10n.text(
                        "Zmień kategorię lub wyczyść frazę wyszukiwania, aby zobaczyć pozostałe wpisy.",
                        en: "Change the category or clear the search query to see other entries."
                    )
            )
            .font(ThemeTypography.caption)
            .foregroundStyle(ThemeColors.textSecondary)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(ThemeSpacing.lg)
    }

    private func applyCategoryFilter(_ category: StartupItemCategory?) {
        if reduceMotion {
            viewModel.selectedCategoryFilter = category
        } else {
            withAnimation(.easeOut(duration: 0.15)) {
                viewModel.selectedCategoryFilter = category
            }
        }
    }
}
