import SwiftUI

struct JunkItemRowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    let item: JunkItem
    let maxSizeBytes: UInt64
    let isSelected: Bool
    let onToggleSelection: () -> Void
    let onRevealInFinder: () -> Void

    private var sizeProportion: Double {
        guard maxSizeBytes > 0 else { return 0 }
        return min(max(Double(item.sizeBytes) / Double(maxSizeBytes), 0), 1)
    }

    private var sizeColor: Color {
        if item.sizeBytes >= 1_073_741_824 {
            return ThemeColors.statusCritical
        } else if item.sizeBytes >= 268_435_456 {
            return ThemeColors.statusElevated
        }
        return ThemeColors.textPrimary
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)

        HStack(spacing: ThemeSpacing.sm) {
            checkboxIndicator

            itemIdentity
                .frame(minWidth: 240, maxWidth: .infinity, alignment: .leading)

            proportionColumn
                .frame(width: 112, alignment: .leading)

            Text(ByteFormatter.formatBytes(item.sizeBytes))
                .font(ThemeTypography.rowValue)
                .fontWeight(.medium)
                .monospacedDigit()
                .foregroundStyle(sizeColor)
                .frame(width: 92, alignment: .trailing)

            actionsColumn
                .frame(width: 60, alignment: .trailing)
        }
        .padding(.horizontal, ThemeSpacing.sm)
        .padding(.vertical, ThemeSpacing.xs)
        .background {
            if isSelected {
                shape
                    .fill(ThemeColors.brandGradient.opacity(0.16))
                    .overlay(shape.strokeBorder(ThemeColors.borderAccent, lineWidth: 1))
            } else if isHovered {
                shape.fill(ThemeColors.bgSurfaceHover)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onToggleSelection)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(item.name), \(item.category.title), \(ByteFormatter.formatBytes(item.sizeBytes)), \(isSelected ? L10n.text("zaznaczone", en: "selected") : L10n.text("odznaczone", en: "unselected"))")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, onToggleSelection)
        .accessibilityAction(named: L10n.text("Pokaż w Finderze", en: "Reveal in Finder"), onRevealInFinder)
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
            Button {
                onToggleSelection()
            } label: {
                Label(
                    isSelected
                        ? L10n.text("Odznacz element", en: "Deselect Item")
                        : L10n.text("Zaznacz do czyszczenia", en: "Select for Cleanup"),
                    systemImage: isSelected ? "minus.circle" : "checkmark.circle"
                )
            }

            Divider()

            Button {
                onRevealInFinder()
            } label: {
                Label(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"), systemImage: "folder")
            }
        }
    }

    private var checkboxIndicator: some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)

        return ZStack {
            if isSelected {
                shape
                    .fill(ThemeColors.brandGradient)
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color(hex: 0xF8FAFC))
            } else {
                shape
                    .fill(ThemeColors.bgElevated)
                    .overlay(shape.strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
            }
        }
        .frame(width: 20, height: 20)
    }

    private var itemIdentity: some View {
        HStack(spacing: ThemeSpacing.sm) {
            ZStack {
                RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                    .fill(ThemeColors.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                            .strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                    )
                Image(systemName: item.category.systemImage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ThemeColors.accentCyan)
            }
            .frame(width: 24, height: 24)

            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                HStack(spacing: ThemeSpacing.xs) {
                    Text(item.name)
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)
                        .lineLimit(1)

                    Text(item.category.title)
                        .font(ThemeTypography.micro)
                        .foregroundStyle(ThemeColors.textPrimary)
                        .padding(.horizontal, ThemeSpacing.xs)
                        .padding(.vertical, ThemeSpacing.xxs)
                        .background(
                            Capsule()
                                .fill(ThemeColors.accentPurple.opacity(0.28))
                        )
                }

                HStack(spacing: ThemeSpacing.xs) {
                    Text(item.path)
                        .font(ThemeTypography.micro)
                        .foregroundStyle(ThemeColors.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    if item.itemCount > 1 {
                        Text(L10n.text("• \(item.itemCount) plików", en: "• \(item.itemCount) files"))
                            .font(ThemeTypography.micro)
                            .monospacedDigit()
                            .foregroundStyle(ThemeColors.textSecondary)
                    }
                }
            }
        }
    }

    private var proportionColumn: some View {
        GradientProgressBar(progress: sizeProportion, height: 6)
    }

    private var actionsColumn: some View {
        Button {
            onRevealInFinder()
        } label: {
            Image(systemName: "folder")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(ThemeColors.textSecondary)
                .frame(width: 24, height: 24)
        }
        .buttonStyle(CompactInteractiveButtonStyle())
        .accessibilityLabel(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"))
        .help(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"))
        .opacity(isHovered || isSelected ? 1 : 0)
        .allowsHitTesting(isHovered || isSelected)
        .accessibilityHidden(!(isHovered || isSelected))
    }
}
