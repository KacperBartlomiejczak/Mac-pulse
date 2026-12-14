import AppKit
import SwiftUI

public struct DuplicateFinderView: View {
    @Bindable private var viewModel: DuplicateFinderViewModel

    public init(viewModel: DuplicateFinderViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
            headerSection

            if let banner = viewModel.statusBannerMessage {
                statusBanner(banner)
            }

            if viewModel.isScanning {
                progressSection
            }

            metricsRow

            resultsCard
        }
        .padding(ThemeSpacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(ThemeColors.bgCanvas)
        .preferredColorScheme(AppearanceMode.current.preferredColorScheme)
        .alert(
            L10n.text("Przenieść pliki do Kosza?", en: "Move files to Trash?"),
            isPresented: Binding(
                get: { viewModel.isConfirmingTrash },
                set: { if !$0 { viewModel.cancelTrash() } }
            )
        ) {
            Button(L10n.text("Anuluj", en: "Cancel"), role: .cancel) {
                viewModel.cancelTrash()
            }
            Button(L10n.text("Przenieś do Kosza", en: "Move to Trash"), role: .destructive) {
                Task { await viewModel.confirmTrash() }
            }
        } message: {
            Text(
                L10n.text(
                    "\(viewModel.selectedFiles.count) plików (\(ByteFormatter.formatBytes(viewModel.selectedBytes))) zostanie przeniesionych do Kosza. Możesz je stamtąd przywrócić.",
                    en: "\(viewModel.selectedFiles.count) files (\(ByteFormatter.formatBytes(viewModel.selectedBytes))) will be moved to Trash. You can restore them from there."
                )
            )
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(L10n.text("Duplikaty i stare pliki", en: "Duplicates & Old Files"))
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(folderDescription)
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            if !viewModel.isShowingHome {
                Button {
                    viewModel.resetToHome()
                } label: {
                    Label(L10n.text("Folder domowy", en: "Home folder"), systemImage: "house")
                }
                .buttonStyle(GamingButtonStyle(variant: .secondary))
                .disabled(viewModel.isScanning)
            }

            Button {
                viewModel.chooseFolder()
            } label: {
                Label(L10n.text("Wybierz folder", en: "Choose Folder"), systemImage: "folder")
            }
            .buttonStyle(GamingButtonStyle(variant: .secondary))
            .disabled(viewModel.isScanning)

            if viewModel.isScanning {
                Button {
                    viewModel.cancelScan()
                } label: {
                    Label(L10n.text("Zatrzymaj", en: "Stop"), systemImage: "stop.fill")
                }
                .buttonStyle(GamingButtonStyle(variant: .secondary))
            } else {
                Button {
                    viewModel.startScan()
                } label: {
                    Label(
                        viewModel.result == nil
                            ? L10n.text("Skanuj", en: "Scan")
                            : L10n.text("Skanuj ponownie", en: "Rescan"),
                        systemImage: "doc.on.doc"
                    )
                }
                .buttonStyle(GamingButtonStyle(variant: .primary))
            }
        }
    }

    private var folderDescription: String {
        let path = (viewModel.rootURL.path as NSString).abbreviatingWithTildeInPath
        if viewModel.isShowingHome {
            return L10n.text(
                "Szukanie w \(path) (bez ~/Library) • pliki od 1 MB",
                en: "Searching \(path) (excluding ~/Library) • files from 1 MB"
            )
        }
        return L10n.text("Szukanie w \(path) • pliki od 1 MB", en: "Searching \(path) • files from 1 MB")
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

    // MARK: - Progress

    private var progressSection: some View {
        let progress = viewModel.progress
        return VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
            HStack {
                Text(progress.phase == .enumerating
                     ? L10n.text("Przeglądanie plików…", en: "Listing files…")
                     : L10n.text("Porównywanie zawartości…", en: "Comparing contents…"))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                Spacer()
                Text(progress.phase == .enumerating
                     ? "\(progress.filesFound)"
                     : "\(progress.filesHashed) / \(progress.filesToHash)")
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textTertiary)
            }

            if let fraction = progress.fractionCompleted {
                GradientProgressBar(progress: fraction, height: 6)
                    .frame(height: 6)
            } else {
                ProgressView()
                    .progressViewStyle(.linear)
                    .tint(ThemeColors.accentPurple)
            }
        }
    }

    // MARK: - Metrics

    private var metricsRow: some View {
        GlassCard {
            HStack(spacing: ThemeSpacing.md) {
                metric(
                    title: L10n.text("GRUPY DUPLIKATÓW", en: "DUPLICATE GROUPS"),
                    value: viewModel.result.map { "\($0.duplicateGroups.count)" } ?? "—",
                    accent: ThemeColors.accentPurple
                )
                metric(
                    title: L10n.text("ZBĘDNE KOPIE", en: "WASTED BY COPIES"),
                    value: viewModel.result == nil ? "—" : ByteFormatter.formatBytes(viewModel.totalWastedBytes),
                    accent: ThemeColors.accentCyan
                )
                metric(
                    title: L10n.text("STARE PLIKI", en: "OLD FILES"),
                    value: viewModel.result == nil ? "—" : ByteFormatter.formatBytes(viewModel.totalStaleBytes),
                    accent: ThemeColors.statusElevated
                )
                metric(
                    title: L10n.text("ZAZNACZONE", en: "SELECTED"),
                    value: viewModel.result == nil ? "—" : ByteFormatter.formatBytes(viewModel.selectedBytes),
                    accent: ThemeColors.statusOptimal
                )
            }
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

    // MARK: - Results

    private var resultsCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                HStack(spacing: ThemeSpacing.md) {
                    Picker(L10n.text("Widok", en: "View"), selection: $viewModel.selectedTab) {
                        ForEach(DuplicateFinderTab.allCases) { tab in
                            Text(tab.title).tag(tab)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 260)

                    if viewModel.selectedTab == .staleFiles {
                        Picker(L10n.text("Nieotwierane od", en: "Not opened for"), selection: $viewModel.staleAge) {
                            ForEach(StaleFileAge.allCases) { age in
                                Text(age.title).tag(age)
                            }
                        }
                        .pickerStyle(.menu)
                        .fixedSize()
                        .font(ThemeTypography.caption)
                    }

                    Spacer()

                    if viewModel.result != nil {
                        Button(L10n.text("Zaznacz wszystko", en: "Select all")) {
                            viewModel.selectAll()
                        }
                        .buttonStyle(CompactInteractiveButtonStyle())
                        .font(ThemeTypography.micro)
                        .foregroundStyle(ThemeColors.accentCyan)

                        Button(L10n.text("Odznacz", en: "Deselect")) {
                            viewModel.deselectAll()
                        }
                        .buttonStyle(CompactInteractiveButtonStyle())
                        .font(ThemeTypography.micro)
                        .foregroundStyle(ThemeColors.accentCyan)
                    }
                }

                Divider().overlay(ThemeColors.borderSubtle)

                resultsList
                    .frame(maxHeight: .infinity, alignment: .top)

                footer
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    @ViewBuilder
    private var resultsList: some View {
        if viewModel.result == nil {
            if viewModel.isScanning {
                placeholder(systemImage: nil, title: L10n.text("Skanowanie…", en: "Scanning…"), detail: nil)
            } else {
                placeholder(
                    systemImage: "doc.on.doc",
                    title: L10n.text("Znajdź zbędne pliki", en: "Find files you don't need"),
                    detail: L10n.text(
                        "Wyszukamy identyczne kopie plików oraz duże pliki (od 50 MB), których nikt dawno nie otwierał.",
                        en: "We'll find identical file copies and large files (50 MB+) you haven't opened in a long time."
                    )
                )
            }
        } else {
            switch viewModel.selectedTab {
            case .duplicates:
                duplicatesList
            case .staleFiles:
                staleList
            }
        }
    }

    @ViewBuilder
    private var duplicatesList: some View {
        if viewModel.duplicateGroups.isEmpty {
            placeholder(
                systemImage: "checkmark.seal",
                title: L10n.text("Brak duplikatów", en: "No duplicates found"),
                detail: L10n.text("Każdy plik w tym folderze jest unikalny.", en: "Every file in this folder is unique.")
            )
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: ThemeSpacing.sm, pinnedViews: []) {
                    ForEach(viewModel.duplicateGroups) { group in
                        VStack(alignment: .leading, spacing: 2) {
                            groupHeader(group)
                            ForEach(group.files) { file in
                                DuplicateFileRowView(
                                    file: file,
                                    rootURL: viewModel.rootURL,
                                    isSelected: viewModel.isSelected(file),
                                    badge: file == group.original ? L10n.text("Oryginał", en: "Original") : nil,
                                    detail: dateDetail(L10n.text("Utworzono", en: "Created"), file.creationDate ?? file.modificationDate),
                                    onToggle: { viewModel.toggle(file) },
                                    onQuickLook: { viewModel.quickLook(file) },
                                    onReveal: { viewModel.revealInFinder(file.url) }
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    private func groupHeader(_ group: DuplicateGroup) -> some View {
        HStack(spacing: ThemeSpacing.xs) {
            Text(L10n.text("Kopii: \(group.files.count) • po \(ByteFormatter.formatBytes(group.sizeBytes))",
                           en: "\(group.files.count) copies • \(ByteFormatter.formatBytes(group.sizeBytes)) each"))
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textTertiary)
            Spacer()
            Text(L10n.text("do odzyskania \(ByteFormatter.formatBytes(group.wastedBytes))",
                           en: "\(ByteFormatter.formatBytes(group.wastedBytes)) reclaimable"))
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.accentCyan)
        }
        .padding(.horizontal, ThemeSpacing.sm)
        .padding(.top, ThemeSpacing.xs)
    }

    @ViewBuilder
    private var staleList: some View {
        let files = viewModel.staleFiles
        if files.isEmpty {
            placeholder(
                systemImage: "checkmark.seal",
                title: L10n.text("Brak starych plików", en: "No old files found"),
                detail: L10n.text(
                    "Żaden plik od 50 MB nie leży nieotwierany dłużej niż \(viewModel.staleAge.title).",
                    en: "No file of 50 MB or more has gone unopened for over \(viewModel.staleAge.title)."
                )
            )
        } else {
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(files) { file in
                        DuplicateFileRowView(
                            file: file,
                            rootURL: viewModel.rootURL,
                            isSelected: viewModel.isSelected(file),
                            badge: nil,
                            detail: dateDetail(L10n.text("Ostatnio użyty", en: "Last used"), file.lastActivityDate),
                            onToggle: { viewModel.toggle(file) },
                            onQuickLook: { viewModel.quickLook(file) },
                            onReveal: { viewModel.revealInFinder(file.url) }
                        )
                    }
                }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: ThemeSpacing.sm) {
            if viewModel.result != nil {
                Text(L10n.text(
                    "Zaznaczone pliki: \(viewModel.selectedFiles.count) • \(ByteFormatter.formatBytes(viewModel.selectedBytes))",
                    en: "\(viewModel.selectedFiles.count) files selected • \(ByteFormatter.formatBytes(viewModel.selectedBytes))"
                ))
                .font(ThemeTypography.caption)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            Button {
                viewModel.requestTrash()
            } label: {
                Label(
                    viewModel.isTrashing
                        ? L10n.text("Usuwanie…", en: "Removing…")
                        : L10n.text("Przenieś do Kosza", en: "Move to Trash"),
                    systemImage: "trash"
                )
            }
            .buttonStyle(GamingButtonStyle(variant: .destructive))
            .disabled(!viewModel.canTrash)
        }
    }

    // MARK: - Helpers

    private func dateDetail(_ label: String, _ date: Date?) -> String {
        guard let date, date != .distantPast else { return "\(label): —" }
        return "\(label): \(date.formatted(date: .abbreviated, time: .omitted))"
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
                    .frame(maxWidth: 420)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(ThemeSpacing.lg)
    }
}
