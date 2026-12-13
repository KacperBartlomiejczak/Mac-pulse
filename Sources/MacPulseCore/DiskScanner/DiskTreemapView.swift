import SwiftUI

struct DiskTreemapView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable var viewModel: DiskScannerViewModel
    @State private var hoveredNodeID: String?

    private var inspectedNode: DiskTreemapNode? {
        if let hoveredID = hoveredNodeID,
           let hovered = viewModel.treemapDisplayChildren.first(where: { $0.id == hoveredID }) {
            return hovered
        }
        return viewModel.selectedTreemapNode
    }

    var body: some View {
        GlassCard {
            VStack(spacing: ThemeSpacing.sm) {
                breadcrumbHeader

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                if let currentNode = viewModel.currentTreemapNode, !viewModel.treemapDisplayChildren.isEmpty {
                    treemapCanvas(for: currentNode)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    Divider()
                        .overlay(ThemeColors.borderSubtle)

                    inspectorFooter(currentParentBytes: currentNode.sizeBytes)
                } else {
                    emptyTreemapState
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Breadcrumb Header

    private var breadcrumbHeader: some View {
        HStack(spacing: ThemeSpacing.sm) {
            if viewModel.canNavigateTreemapUp {
                Button {
                    performNavigation {
                        viewModel.navigateTreemapUp()
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(ThemeColors.textPrimary)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(CompactInteractiveButtonStyle(showsIdleBackground: true))
                .accessibilityLabel(L10n.text("Wróć do folderu nadrzędnego", en: "Go to parent folder"))
                .help(L10n.text("Wróć poziom wyżej", en: "Go up one level"))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: ThemeSpacing.xxs) {
                    let crumbs = viewModel.treemapBreadcrumbs
                    ForEach(Array(crumbs.enumerated()), id: \.element.id) { index, crumb in
                        let isLast = index == crumbs.count - 1
                        if index > 0 {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(ThemeColors.textTertiary)
                        }

                        Button {
                            performNavigation {
                                viewModel.navigateTreemap(to: crumb.id)
                            }
                        } label: {
                            HStack(spacing: ThemeSpacing.xxs) {
                                if index == 0 {
                                    Image(systemName: "internaldrive.fill")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(ThemeColors.accentPurple)
                                }
                                Text(crumb.name)
                                    .font(ThemeTypography.caption)
                                    .fontWeight(isLast ? .semibold : .regular)
                                    .foregroundStyle(isLast ? ThemeColors.textPrimary : ThemeColors.textSecondary)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, ThemeSpacing.xs)
                            .padding(.vertical, ThemeSpacing.xxs)
                        }
                        .buttonStyle(CompactInteractiveButtonStyle(isSelected: isLast))
                        .disabled(isLast)
                    }
                }
            }

            Spacer(minLength: ThemeSpacing.xs)

            if let current = viewModel.currentTreemapNode {
                HStack(spacing: ThemeSpacing.sm) {
                    legendDot(color: ThemeColors.accentPurple, label: L10n.text("Foldery", en: "Folders"))
                    legendDot(color: ThemeColors.accentBlue, label: L10n.text("Wideo", en: "Video"))
                    legendDot(color: ThemeColors.accentCyan, label: L10n.text("Obrazy", en: "Images"))
                    legendDot(color: ThemeColors.statusElevated, label: L10n.text("Archiwa", en: "Archives"))

                    Text(ByteFormatter.formatBytes(current.sizeBytes))
                        .font(ThemeTypography.rowPrimary)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                        .padding(.leading, ThemeSpacing.xs)
                }
            }
        }
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: ThemeSpacing.xxs) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(ThemeTypography.micro)
                .foregroundStyle(ThemeColors.textTertiary)
        }
    }

    // MARK: - Treemap Canvas

    private func treemapCanvas(for currentNode: DiskTreemapNode) -> some View {
        GeometryReader { proxy in
            let bounds = CGRect(origin: .zero, size: proxy.size)
            let tiles = SquarifiedTreemapLayout.layout(
                nodes: viewModel.treemapDisplayChildren,
                in: bounds,
                padding: ThemeSpacing.xxs,
                maxTiles: 42
            )

            ZStack(alignment: .topLeading) {
                ForEach(tiles) { tile in
                    DiskTreemapTileView(
                        tile: tile,
                        isSelected: viewModel.selectedTreemapNodeID == tile.node.id,
                        isHovered: hoveredNodeID == tile.node.id,
                        onHoverChange: { hovering in
                            if hovering {
                                hoveredNodeID = tile.node.id
                            } else if hoveredNodeID == tile.node.id {
                                hoveredNodeID = nil
                            }
                        },
                        onSelect: {
                            viewModel.selectedTreemapNodeID = tile.node.id
                        },
                        onDrillDown: {
                            performNavigation {
                                hoveredNodeID = nil
                                viewModel.drillIntoTreemap(node: tile.node)
                            }
                        },
                        onQuickLook: {
                            viewModel.quickLook(node: tile.node)
                        },
                        onRevealInFinder: {
                            viewModel.revealInFinder(node: tile.node)
                        },
                        onMoveToTrash: {
                            viewModel.requestMoveToTrash(node: tile.node)
                        }
                    )
                    .offset(x: tile.rect.minX, y: tile.rect.minY)
                }
            }
            .id(currentNode.id)
        }
        .frame(minHeight: 260)
    }

    // MARK: - Inspector Footer

    private func inspectorFooter(currentParentBytes: UInt64) -> some View {
        HStack(spacing: ThemeSpacing.md) {
            if let node = inspectedNode {
                let share = currentParentBytes > 0
                    ? (Double(node.sizeBytes) / Double(currentParentBytes)) * 100
                    : 0

                VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                    HStack(spacing: ThemeSpacing.xs) {
                        Text(node.name)
                            .font(ThemeTypography.rowPrimary)
                            .foregroundStyle(ThemeColors.textPrimary)
                            .lineLimit(1)

                        Text(ByteFormatter.formatBytes(node.sizeBytes))
                            .font(ThemeTypography.caption)
                            .fontWeight(.semibold)
                            .monospacedDigit()
                            .foregroundStyle(ThemeColors.accentCyan)

                        Text(String(format: "(%.1f%%)", share))
                            .font(ThemeTypography.micro)
                            .monospacedDigit()
                            .foregroundStyle(ThemeColors.textSecondary)

                        if node.kind == .folder {
                            Text(L10n.text("• \(node.itemCount) plików", en: "• \(node.itemCount) files"))
                                .font(ThemeTypography.micro)
                                .monospacedDigit()
                                .foregroundStyle(ThemeColors.textTertiary)
                        }
                    }

                    Text(node.path)
                        .font(ThemeTypography.micro)
                        .foregroundStyle(ThemeColors.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer()

                HStack(spacing: ThemeSpacing.xs) {
                    if node.canDrillDown {
                        Button {
                            performNavigation {
                                hoveredNodeID = nil
                                viewModel.drillIntoTreemap(node: node)
                            }
                        } label: {
                            Label(L10n.text("Wejdź", en: "Open"), systemImage: "arrow.down.right.square")
                        }
                        .buttonStyle(GamingButtonStyle(variant: .secondary))
                    }

                    if !node.isAggregatedOther {
                        actionIconButton(
                            systemImage: "eye",
                            helpText: L10n.text("Szybki podgląd (Quick Look)", en: "Quick Look"),
                            tint: ThemeColors.textSecondary
                        ) {
                            viewModel.quickLook(node: node)
                        }

                        actionIconButton(
                            systemImage: "folder",
                            helpText: L10n.text("Pokaż w Finderze", en: "Reveal in Finder"),
                            tint: ThemeColors.textSecondary
                        ) {
                            viewModel.revealInFinder(node: node)
                        }

                        actionIconButton(
                            systemImage: "trash",
                            helpText: L10n.text("Przenieś do Kosza", en: "Move to Trash"),
                            tint: ThemeColors.statusCritical
                        ) {
                            viewModel.requestMoveToTrash(node: node)
                        }
                    }
                }
            } else {
                Image(systemName: "hand.point.up.left")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ThemeColors.textTertiary)

                Text(L10n.text(
                    "Najedź lub kliknij kafelek, aby zobaczyć szczegóły. Kliknij dwukrotnie folder, aby wejść głębiej.",
                    en: "Hover or click a tile to inspect details. Double-click a folder to drill down."
                ))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)

                Spacer()
            }
        }
        .frame(minHeight: 36)
    }

    private func actionIconButton(
        systemImage: String,
        helpText: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 28, height: 28)
        }
        .buttonStyle(CompactInteractiveButtonStyle(showsIdleBackground: true))
        .accessibilityLabel(helpText)
        .help(helpText)
    }

    // MARK: - Empty State

    private var emptyTreemapState: some View {
        VStack(spacing: ThemeSpacing.sm) {
            Image(systemName: viewModel.hasScanned ? "square.grid.2x2" : "internaldrive")
                .font(.system(size: 32, weight: .semibold))
                .foregroundStyle(ThemeColors.accentPurple)

            if viewModel.isScanning {
                Text(L10n.text("Budowanie mapy zajętości dysku…", en: "Building disk usage map…"))
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textSecondary)
            } else if !viewModel.hasScanned {
                Text(L10n.text("Mapa dysku gotowa do wygenerowania", en: "Disk map ready to generate"))
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(L10n.text(
                    "Wybierz katalog powyżej i kliknij „Skanuj”, aby zobaczyć wizualną mapę zajętości.",
                    en: "Choose a folder above and click “Scan” to view the visual disk map."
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
                Text(L10n.text("Brak elementów w tym widoku mapy", en: "No items in this map view"))
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textSecondary)

                if !viewModel.searchText.isEmpty {
                    Button(L10n.text("Wyczyść wyszukiwanie", en: "Clear Search")) {
                        viewModel.searchText = ""
                    }
                    .buttonStyle(GamingButtonStyle(variant: .secondary))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(ThemeSpacing.xl)
    }

    private func performNavigation(_ action: () -> Void) {
        if reduceMotion {
            action()
        } else {
            withAnimation(.spring(duration: 0.3, bounce: 0.15)) {
                action()
            }
        }
    }
}
