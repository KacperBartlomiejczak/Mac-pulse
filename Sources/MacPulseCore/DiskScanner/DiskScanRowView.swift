import SwiftUI

public struct DiskScanRowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    private let entry: DiskScanEntry
    private let maxSizeBytes: UInt64
    private let isSelected: Bool
    private let onSelect: () -> Void
    private let onQuickLook: () -> Void
    private let onRevealInFinder: () -> Void
    private let onMoveToTrash: () -> Void

    public init(
        entry: DiskScanEntry,
        maxSizeBytes: UInt64,
        isSelected: Bool,
        onSelect: @escaping () -> Void,
        onQuickLook: @escaping () -> Void,
        onRevealInFinder: @escaping () -> Void,
        onMoveToTrash: @escaping () -> Void
    ) {
        self.entry = entry
        self.maxSizeBytes = maxSizeBytes
        self.isSelected = isSelected
        self.onSelect = onSelect
        self.onQuickLook = onQuickLook
        self.onRevealInFinder = onRevealInFinder
        self.onMoveToTrash = onMoveToTrash
    }

    public var body: some View {
        HStack(spacing: ThemeSpacing.sm) {
            nameAndPathColumn
                .frame(minWidth: 240, maxWidth: .infinity, alignment: .leading)

            proportionColumn
                .frame(width: 120, alignment: .leading)

            Text(ByteFormatter.formatBytes(entry.sizeBytes))
                .font(ThemeTypography.rowValue)
                .fontWeight(.semibold)
                .monospacedDigit()
                .foregroundStyle(sizeColor)
                .frame(width: 92, alignment: .trailing)

            Text(formattedDate)
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textSecondary)
                .frame(width: 100, alignment: .trailing)

            actionsColumn
                .frame(width: 88, alignment: .trailing)
        }
        .padding(.horizontal, ThemeSpacing.sm)
        .padding(.vertical, ThemeSpacing.xs)
        .background(rowBackground)
        .contentShape(Rectangle())
        .onTapGesture {
            onSelect()
        }
        .onHover { hovering in
            if reduceMotion {
                isHovered = hovering
            } else {
                withAnimation(.easeOut(duration: 0.14)) {
                    isHovered = hovering
                }
            }
        }
        .contextMenu {
            Button(L10n.text("Podgląd (Quick Look)", en: "Quick Look"), systemImage: "eye") {
                onQuickLook()
            }

            Button(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"), systemImage: "folder") {
                onRevealInFinder()
            }

            Divider()

            Button(L10n.text("Przenieś do Kosza…", en: "Move to Trash…"), systemImage: "trash", role: .destructive) {
                onMoveToTrash()
            }
        }
    }

    private var nameAndPathColumn: some View {
        HStack(spacing: ThemeSpacing.sm) {
            Image(nsImage: DiskItemIconCache.shared.icon(for: entry.path))
                .resizable()
                .interpolation(.high)
                .frame(width: 24, height: 24)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                HStack(spacing: ThemeSpacing.xs) {
                    Text(entry.name)
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    badgeView
                }

                Text(entry.path)
                    .font(ThemeTypography.micro)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
    }

    @ViewBuilder
    private var badgeView: some View {
        if entry.kind == .folder, let count = entry.itemCount {
            Text(L10n.text("\(count) plików", en: "\(count) files"))
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textSecondary)
                .padding(.horizontal, ThemeSpacing.xs)
                .padding(.vertical, ThemeSpacing.xxs)
                .background(
                    Capsule()
                        .fill(ThemeColors.bgElevated)
                        .overlay(Capsule().strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
                )
        } else if entry.kind == .file {
            Text(entry.category.title)
                .font(ThemeTypography.micro)
                .foregroundStyle(ThemeColors.textSecondary)
                .padding(.horizontal, ThemeSpacing.xs)
                .padding(.vertical, ThemeSpacing.xxs)
                .background(
                    Capsule()
                        .fill(ThemeColors.bgElevated)
                        .overlay(Capsule().strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
                )
        }
    }

    private var proportionColumn: some View {
        let ratio = maxSizeBytes > 0 ? min(max(Double(entry.sizeBytes) / Double(maxSizeBytes), 0.04), 1.0) : 0

        return GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(ThemeColors.bgElevated)

                Capsule()
                    .fill(proportionFill)
                    .frame(width: max(4, geometry.size.width * ratio))
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }

    private var proportionFill: AnyShapeStyle {
        if entry.isVeryLarge {
            return AnyShapeStyle(ThemeColors.statusCritical)
        }
        return AnyShapeStyle(ThemeColors.brandHorizontalGradient)
    }

    private var actionsColumn: some View {
        HStack(spacing: ThemeSpacing.xs) {
            Button {
                onQuickLook()
            } label: {
                Image(systemName: "eye")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ThemeColors.textSecondary)
                    .frame(width: 24, height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                            .fill(ThemeColors.bgElevated)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.text("Podgląd Quick Look dla \(entry.name)", en: "Quick Look preview for \(entry.name)"))
            .help(L10n.text("Podgląd (Quick Look)", en: "Quick Look"))

            Button {
                onRevealInFinder()
            } label: {
                Image(systemName: "folder")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ThemeColors.textSecondary)
                    .frame(width: 24, height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                            .fill(ThemeColors.bgElevated)
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.text("Pokaż \(entry.name) w Finderze", en: "Reveal \(entry.name) in Finder"))
            .help(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"))

            Button {
                onMoveToTrash()
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ThemeColors.statusCritical)
                    .frame(width: 24, height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                            .fill(ThemeColors.statusCritical.opacity(0.14))
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.text("Przenieś \(entry.name) do Kosza", en: "Move \(entry.name) to Trash"))
            .help(L10n.text("Przenieś do Kosza", en: "Move to Trash"))
        }
        .opacity(isHovered || isSelected ? 1 : 0.72)
    }

    @ViewBuilder
    private var rowBackground: some View {
        let shape = RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
        if isSelected {
            shape
                .fill(ThemeColors.brandGradient.opacity(0.18))
                .overlay(shape.strokeBorder(ThemeColors.borderAccent, lineWidth: 1))
        } else if isHovered {
            shape.fill(ThemeColors.bgSurfaceHover)
        } else {
            Color.clear
        }
    }

    private var sizeColor: Color {
        if entry.isVeryLarge {
            return ThemeColors.statusCritical
        }
        if entry.isLarge {
            return ThemeColors.statusElevated
        }
        return ThemeColors.textPrimary
    }

    private var formattedDate: String {
        guard let date = entry.modifiedDate else {
            return "—"
        }
        return Self.dateFormatter.string(from: date)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}
