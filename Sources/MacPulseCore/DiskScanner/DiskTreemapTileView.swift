import SwiftUI

struct DiskTreemapTileView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lastTapInstant: ContinuousClock.Instant?

    let tile: DiskTreemapTile
    let isSelected: Bool
    let isHovered: Bool
    let onHoverChange: (Bool) -> Void
    let onSelect: () -> Void
    let onDrillDown: () -> Void
    let onQuickLook: () -> Void
    let onRevealInFinder: () -> Void
    let onMoveToTrash: () -> Void

    private var accentColor: Color {
        if tile.node.isAggregatedOther {
            return ThemeColors.textTertiary
        }
        if tile.node.kind == .folder {
            return ThemeColors.accentPurple
        }
        switch tile.node.category {
        case .video:
            return ThemeColors.accentBlue
        case .image:
            return ThemeColors.accentCyan
        case .archive, .diskImage:
            return ThemeColors.statusElevated
        case .audio:
            return ThemeColors.statusOptimal
        case .document:
            return ThemeColors.accentIndigo
        case .all, .other:
            return ThemeColors.textTertiary
        }
    }

    private var percentageText: String {
        let percent = tile.shareOfParent * 100
        if percent >= 10 {
            return String(format: "%.0f%%", percent)
        }
        return String(format: "%.1f%%", percent)
    }

    private var showsFullDetails: Bool {
        tile.rect.width >= 116 && tile.rect.height >= 64
    }

    private var showsCompactDetails: Bool {
        tile.rect.width >= 68 && tile.rect.height >= 36
    }

    private var showsTitleOnly: Bool {
        tile.rect.width >= 44 && tile.rect.height >= 22
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)

        ZStack(alignment: .topLeading) {
            shape
                .fill(ThemeColors.bgElevated)

            shape
                .fill(
                    LinearGradient(
                        colors: [
                            accentColor.opacity(isHovered || isSelected ? 0.34 : 0.22),
                            accentColor.opacity(isHovered || isSelected ? 0.16 : 0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            if showsFullDetails {
                fullContent
            } else if showsCompactDetails {
                compactContent
            } else if showsTitleOnly {
                minimalContent
            }
        }
        .clipShape(shape)
        .overlay(
            shape.strokeBorder(
                isSelected
                    ? ThemeColors.borderAccent
                    : (isHovered ? accentColor.opacity(0.8) : accentColor.opacity(0.32)),
                lineWidth: isSelected ? 1.5 : 1
            )
        )
        .shadow(
            color: isSelected ? ThemeColors.brandGlowColor.opacity(0.28) : .clear,
            radius: isSelected ? 12 : 0,
            y: isSelected ? 4 : 0
        )
        .frame(width: tile.rect.width, height: tile.rect.height)
        .contentShape(shape)
        .onHover { hovering in
            if reduceMotion {
                onHoverChange(hovering)
            } else {
                withAnimation(.easeOut(duration: 0.14)) {
                    onHoverChange(hovering)
                }
            }
        }
        .onTapGesture {
            handleZeroLatencyTap()
        }
        .contextMenu {
            if tile.node.canDrillDown {
                Button {
                    onDrillDown()
                } label: {
                    Label(L10n.text("Wejdź do folderu", en: "Open Folder"), systemImage: "arrow.down.right.square")
                }
                Divider()
            }

            if !tile.node.isAggregatedOther {
                Button {
                    onQuickLook()
                } label: {
                    Label(L10n.text("Szybki podgląd (Quick Look)", en: "Quick Look"), systemImage: "eye")
                }

                Button {
                    onRevealInFinder()
                } label: {
                    Label(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"), systemImage: "folder")
                }

                Divider()

                Button(role: .destructive) {
                    onMoveToTrash()
                } label: {
                    Label(L10n.text("Przenieś do Kosza…", en: "Move to Trash…"), systemImage: "trash")
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityHint(accessibilityHintText)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            onSelect()
        }
        .accessibilityAction(named: L10n.text("Wejdź do folderu", en: "Open Folder")) {
            if tile.node.canDrillDown {
                onDrillDown()
            }
        }
        .accessibilityAction(named: L10n.text("Szybki podgląd", en: "Quick Look")) {
            if !tile.node.isAggregatedOther {
                onQuickLook()
            }
        }
        .help("\(tile.node.name) — \(ByteFormatter.formatBytes(tile.node.sizeBytes)) (\(percentageText))")
    }

    private func handleZeroLatencyTap() {
        let now = ContinuousClock.now
        onSelect()

        if let previous = lastTapInstant, now - previous <= .milliseconds(350) {
            lastTapInstant = nil
            if tile.node.canDrillDown {
                onDrillDown()
            } else if !tile.node.isAggregatedOther {
                onQuickLook()
            }
        } else {
            lastTapInstant = now
        }
    }

    private var fullContent: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
            HStack(spacing: ThemeSpacing.xxs) {
                Image(systemName: tileIconName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(accentColor)

                Text(tile.node.name)
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Spacer(minLength: 4)

                if tile.node.canDrillDown {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(ThemeColors.textSecondary)
                }
            }

            Spacer(minLength: 0)

            HStack(alignment: .firstTextBaseline, spacing: ThemeSpacing.xs) {
                Text(ByteFormatter.formatBytes(tile.node.sizeBytes))
                    .font(ThemeTypography.caption)
                    .fontWeight(.semibold)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Text(percentageText)
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
            }
        }
        .padding(ThemeSpacing.xs)
    }

    private var compactContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(tile.node.name)
                .font(ThemeTypography.micro)
                .fontWeight(.semibold)
                .foregroundStyle(ThemeColors.textPrimary)
                .lineLimit(1)
                .truncationMode(.middle)

            Text(ByteFormatter.formatBytes(tile.node.sizeBytes))
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textSecondary)
                .lineLimit(1)
        }
        .padding(.horizontal, ThemeSpacing.xs)
        .padding(.vertical, ThemeSpacing.xxs)
    }

    private var minimalContent: some View {
        Text(tile.node.name)
            .font(ThemeTypography.micro)
            .foregroundStyle(ThemeColors.textPrimary)
            .lineLimit(1)
            .truncationMode(.tail)
            .padding(.horizontal, ThemeSpacing.xxs)
            .frame(maxHeight: .infinity, alignment: .center)
    }

    private var tileIconName: String {
        if tile.node.isAggregatedOther {
            return "square.stack.3d.up"
        }
        if tile.node.kind == .folder {
            return "folder.fill"
        }
        return tile.node.category.systemImage
    }

    private var accessibilityDescription: String {
        let kindLabel = tile.node.kind == .folder ? L10n.text("Folder", en: "Folder") : L10n.text("Plik", en: "File")
        return "\(kindLabel) \(tile.node.name), \(ByteFormatter.formatBytes(tile.node.sizeBytes)), \(percentageText)"
    }

    private var accessibilityHintText: String {
        if tile.node.canDrillDown {
            return L10n.text(
                "Kliknij, aby zaznaczyć, lub kliknij dwukrotnie, aby otworzyć folder w mapie.",
                en: "Click to select, or double-click to open folder in map."
            )
        }
        if tile.node.isAggregatedOther {
            return L10n.text(
                "Zgrupowane mniejsze pliki w tym folderze.",
                en: "Grouped smaller files in this folder."
            )
        }
        return L10n.text(
            "Kliknij, aby zaznaczyć, lub kliknij dwukrotnie, aby otworzyć szybki podgląd.",
            en: "Click to select, or double-click to open Quick Look."
        )
    }
}
