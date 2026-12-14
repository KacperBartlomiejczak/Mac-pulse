import AppKit
import SwiftUI

public struct AppUninstallerView: View {
    @Bindable private var viewModel: AppUninstallerViewModel

    public init(viewModel: AppUninstallerViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
            headerSection

            if let banner = viewModel.statusBannerMessage {
                statusBanner(banner)
            }

            HStack(alignment: .top, spacing: ThemeSpacing.md) {
                appListCard
                    .frame(width: 320)
                detailCard
            }
        }
        .padding(ThemeSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(ThemeColors.bgCanvas)
        .preferredColorScheme(AppearanceMode.current.preferredColorScheme)
        .task {
            await viewModel.loadIfNeeded()
        }
        .alert(
            L10n.text("Odinstalować aplikację?", en: "Uninstall app?"),
            isPresented: Binding(
                get: { viewModel.isConfirmingUninstall },
                set: { if !$0 { viewModel.cancelUninstall() } }
            )
        ) {
            Button(L10n.text("Anuluj", en: "Cancel"), role: .cancel) {
                viewModel.cancelUninstall()
            }
            Button(L10n.text("Przenieś do Kosza", en: "Move to Trash"), role: .destructive) {
                Task { await viewModel.confirmUninstall() }
            }
        } message: {
            Text(
                L10n.text(
                    "„\(viewModel.selectedApp?.name ?? "")” oraz \(viewModel.selectedLeftoverIDs.count) powiązanych elementów (\(ByteFormatter.formatBytes(viewModel.totalSelectedBytes))) zostanie przeniesionych do Kosza. Możesz je stamtąd przywrócić.",
                    en: "\"\(viewModel.selectedApp?.name ?? "")\" and \(viewModel.selectedLeftoverIDs.count) related items (\(ByteFormatter.formatBytes(viewModel.totalSelectedBytes))) will be moved to Trash. You can restore them from there."
                )
            )
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(L10n.text("Dezinstalator", en: "Uninstaller"))
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(L10n.text(
                    "Usuwaj aplikacje razem z ich resztkami w ~/Library",
                    en: "Remove apps together with their leftovers in ~/Library"
                ))
                .font(ThemeTypography.caption)
                .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            Button {
                Task { await viewModel.refresh() }
            } label: {
                Label(
                    viewModel.isLoadingApps
                        ? L10n.text("Skanowanie…", en: "Scanning…")
                        : L10n.text("Odśwież", en: "Refresh"),
                    systemImage: "arrow.clockwise"
                )
            }
            .buttonStyle(GamingButtonStyle(variant: .secondary))
            .disabled(viewModel.isLoadingApps)
        }
    }

    private func statusBanner(_ message: String) -> some View {
        HStack(spacing: ThemeSpacing.sm) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(ThemeColors.accentCyan)

            Text(message)
                .font(ThemeTypography.caption)
                .foregroundStyle(ThemeColors.textPrimary)

            Spacer()

            if viewModel.needsAppManagementPermission {
                Button {
                    viewModel.openAppManagementSettings()
                } label: {
                    Label(L10n.text("Otwórz Ustawienia", en: "Open Settings"), systemImage: "gearshape")
                }
                .buttonStyle(GamingButtonStyle(variant: .secondary))
            }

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

    // MARK: - App List

    private var appListCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                HStack {
                    Text(L10n.text("APLIKACJE", en: "APPLICATIONS"))
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textSecondary)
                    Spacer()
                    Text("\(viewModel.filteredApps.count)")
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textTertiary)
                }

                searchField

                Divider().overlay(ThemeColors.borderSubtle)

                if viewModel.isLoadingApps && !viewModel.hasLoaded {
                    placeholder(
                        systemImage: nil,
                        title: L10n.text("Wczytywanie aplikacji…", en: "Loading apps…"),
                        detail: nil
                    )
                } else if viewModel.filteredApps.isEmpty {
                    placeholder(
                        systemImage: "app.dashed",
                        title: L10n.text("Brak aplikacji", en: "No apps found"),
                        detail: nil
                    )
                } else {
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(viewModel.filteredApps) { app in
                                InstalledAppRowView(
                                    app: app,
                                    isSelected: viewModel.selectedApp?.id == app.id
                                ) {
                                    Task { await viewModel.select(app) }
                                }
                            }
                        }
                    }
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    private var searchField: some View {
        HStack(spacing: ThemeSpacing.xs) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ThemeColors.textTertiary)

            TextField(L10n.text("Szukaj aplikacji…", en: "Search apps…"), text: $viewModel.searchText)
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
    }

    // MARK: - Detail

    private var detailCard: some View {
        GlassCard(isHighlighted: viewModel.selectedApp != nil) {
            Group {
                if let app = viewModel.selectedApp {
                    appDetail(app)
                } else {
                    placeholder(
                        systemImage: "trash.slash",
                        title: L10n.text("Wybierz aplikację", en: "Select an app"),
                        detail: L10n.text(
                            "Pokażemy, ile miejsca zajmuje i jakie pliki zostawia w systemie.",
                            en: "We'll show how much space it uses and which files it leaves behind."
                        )
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private func appDetail(_ app: InstalledApp) -> some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.md) {
            HStack(spacing: ThemeSpacing.md) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 56, height: 56)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                    Text(app.name)
                        .font(ThemeTypography.sectionTitle)
                        .foregroundStyle(ThemeColors.textPrimary)
                        .lineLimit(1)
                    Text([app.version.map { "v\($0)" }, app.bundleID].compactMap { $0 }.joined(separator: " • "))
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer()

                Button {
                    viewModel.revealInFinder(app.url)
                } label: {
                    Label(L10n.text("Finder", en: "Finder"), systemImage: "folder")
                }
                .buttonStyle(GamingButtonStyle(variant: .secondary))
            }

            HStack(spacing: ThemeSpacing.md) {
                metric(
                    title: L10n.text("APLIKACJA", en: "APP BUNDLE"),
                    value: viewModel.scan.map { ByteFormatter.formatBytes($0.appSizeBytes) } ?? "—",
                    accent: ThemeColors.accentPurple
                )
                metric(
                    title: L10n.text("RESZTKI", en: "LEFTOVERS"),
                    value: viewModel.scan == nil ? "—" : ByteFormatter.formatBytes(viewModel.selectedLeftoversBytes),
                    accent: ThemeColors.accentCyan
                )
                metric(
                    title: L10n.text("RAZEM DO ODZYSKANIA", en: "TOTAL TO RECLAIM"),
                    value: viewModel.scan == nil ? "—" : ByteFormatter.formatBytes(viewModel.totalSelectedBytes),
                    accent: ThemeColors.statusOptimal
                )
            }

            HStack {
                Text(L10n.text("POWIĄZANE PLIKI", en: "RELATED FILES"))
                    .font(ThemeTypography.cardHeader)
                    .tracking(0.5)
                    .foregroundStyle(ThemeColors.textSecondary)
                Spacer()
                if !viewModel.leftovers.isEmpty {
                    let allSelected = viewModel.selectedLeftoverIDs.count == viewModel.leftovers.count
                    Button(allSelected
                           ? L10n.text("Odznacz wszystko", en: "Deselect all")
                           : L10n.text("Zaznacz wszystko", en: "Select all")) {
                        viewModel.setAllLeftoversSelected(!allSelected)
                    }
                    .buttonStyle(CompactInteractiveButtonStyle())
                    .font(ThemeTypography.micro)
                    .foregroundStyle(ThemeColors.accentCyan)
                }
            }

            Divider().overlay(ThemeColors.borderSubtle)

            if viewModel.isScanningLeftovers {
                placeholder(
                    systemImage: nil,
                    title: L10n.text("Szukanie resztek…", en: "Searching for leftovers…"),
                    detail: nil
                )
            } else if viewModel.leftovers.isEmpty {
                placeholder(
                    systemImage: "checkmark.seal",
                    title: L10n.text("Brak resztek", en: "No leftovers found"),
                    detail: L10n.text(
                        "Ta aplikacja nie zostawiła plików w ~/Library.",
                        en: "This app left no files in ~/Library."
                    )
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(viewModel.leftovers) { leftover in
                            AppLeftoverRowView(
                                leftover: leftover,
                                isSelected: viewModel.isLeftoverSelected(leftover),
                                onToggle: { viewModel.toggleLeftover(leftover) },
                                onReveal: { viewModel.revealInFinder(leftover.url) }
                            )
                        }
                    }
                }
            }

            footer(app)
        }
    }

    private func footer(_ app: InstalledApp) -> some View {
        HStack(spacing: ThemeSpacing.sm) {
            if app.isProtected {
                Label(
                    L10n.text("Aplikacja chroniona — nie można jej usunąć", en: "Protected app — cannot be removed"),
                    systemImage: "lock.fill"
                )
                .font(ThemeTypography.caption)
                .foregroundStyle(ThemeColors.textTertiary)
            } else if app.isRunning {
                Label(
                    L10n.text("Aplikacja jest uruchomiona — zamknij ją przed usunięciem", en: "App is running — quit it before removing"),
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(ThemeTypography.caption)
                .foregroundStyle(ThemeColors.statusElevated)
            }

            Spacer()

            Button {
                viewModel.requestUninstall()
            } label: {
                Label(
                    viewModel.isUninstalling
                        ? L10n.text("Usuwanie…", en: "Removing…")
                        : L10n.text("Odinstaluj", en: "Uninstall"),
                    systemImage: "trash"
                )
            }
            .buttonStyle(GamingButtonStyle(variant: .destructive))
            .disabled(!viewModel.canUninstall)
        }
    }

    private func metric(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
            HStack(spacing: ThemeSpacing.xs) {
                Circle().fill(accent).frame(width: 8, height: 8)
                Text(title)
                    .font(ThemeTypography.micro)
                    .tracking(0.5)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
            }
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textPrimary)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func placeholder(systemImage: String?, title: String, detail: String?) -> some View {
        VStack(spacing: ThemeSpacing.xs) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 32, weight: .light))
                    .foregroundStyle(ThemeColors.textTertiary)
            } else {
                ProgressView()
                    .controlSize(.regular)
                    .tint(ThemeColors.accentPurple)
            }
            Text(title)
                .font(ThemeTypography.rowPrimary)
                .foregroundStyle(ThemeColors.textPrimary)
            if let detail {
                Text(detail)
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(ThemeSpacing.lg)
    }
}
