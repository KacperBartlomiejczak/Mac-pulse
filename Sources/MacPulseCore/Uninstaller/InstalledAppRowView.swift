import AppKit
import SwiftUI

struct InstalledAppRowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    let app: InstalledApp
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: ThemeSpacing.sm) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 28, height: 28)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(app.name)
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)
                        .lineLimit(1)

                    Text(app.bundleID ?? app.url.path)
                        .font(ThemeTypography.micro)
                        .foregroundStyle(ThemeColors.textTertiary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer(minLength: ThemeSpacing.xs)

                if app.isRunning {
                    Circle()
                        .fill(ThemeColors.statusOptimal)
                        .frame(width: 6, height: 6)
                        .accessibilityLabel(L10n.text("Uruchomiona", en: "Running"))
                }

                if app.isProtected {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(ThemeColors.textTertiary)
                        .accessibilityLabel(L10n.text("Chroniona", en: "Protected"))
                }
            }
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
            .background {
                let shape = RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                if isSelected {
                    shape
                        .fill(ThemeColors.accentPurple.opacity(0.18))
                        .overlay(shape.strokeBorder(ThemeColors.borderAccent, lineWidth: 1))
                } else if isHovered {
                    shape.fill(ThemeColors.bgSurfaceHover)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous))
        }
        .buttonStyle(.plain)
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
