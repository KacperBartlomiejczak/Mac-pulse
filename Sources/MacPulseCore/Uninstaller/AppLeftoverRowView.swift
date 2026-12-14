import SwiftUI

struct AppLeftoverRowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    let leftover: AppLeftover
    let isSelected: Bool
    let onToggle: () -> Void
    let onReveal: () -> Void

    var body: some View {
        HStack(spacing: ThemeSpacing.sm) {
            Toggle(isOn: Binding(get: { isSelected }, set: { _ in onToggle() })) {
                EmptyView()
            }
            .toggleStyle(.checkbox)
            .tint(ThemeColors.accentPurple)
            .labelsHidden()
            .accessibilityLabel(leftover.name)

            Image(systemName: leftover.location.systemImage)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(ThemeColors.accentCyan)
                .frame(width: 20)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(leftover.name)
                    .font(ThemeTypography.rowPrimary)
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                Text(leftover.location.title)
                    .font(ThemeTypography.micro)
                    .foregroundStyle(ThemeColors.textTertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: ThemeSpacing.xs)

            Text(ByteFormatter.formatBytes(leftover.sizeBytes))
                .font(ThemeTypography.rowValue)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textSecondary)

            Button(action: onReveal) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ThemeColors.textSecondary)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(CompactInteractiveButtonStyle())
            .help(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"))
            .accessibilityLabel(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"))
            .opacity(isHovered ? 1 : 0.5)
        }
        .padding(.horizontal, ThemeSpacing.sm)
        .padding(.vertical, ThemeSpacing.xs)
        .background {
            if isHovered {
                RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                    .fill(ThemeColors.bgSurfaceHover)
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous))
        .onTapGesture(perform: onToggle)
        .onHover { hovering in
            if reduceMotion {
                isHovered = hovering
            } else {
                withAnimation(.easeOut(duration: 0.14)) {
                    isHovered = hovering
                }
            }
        }
    }
}
