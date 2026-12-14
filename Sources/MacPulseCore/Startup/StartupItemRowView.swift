import AppKit
import SwiftUI

struct StartupItemRowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    let item: StartupItem
    let isBusy: Bool
    let onToggleEnabled: (Bool) -> Void
    let onRevealInFinder: () -> Void
    let onRequestTrash: () -> Void
    let onOpenSystemSettings: () -> Void

    var body: some View {
        HStack(spacing: ThemeSpacing.sm) {
            itemIcon

            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                HStack(spacing: ThemeSpacing.xs) {
                    Text(item.displayName)
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)
                        .lineLimit(1)

                    categoryBadge

                    if item.runAtLoad {
                        metaBadge(L10n.text("Przy starcie", en: "Run at Load"))
                    }

                    if item.keepAlive {
                        metaBadge(L10n.text("W tle", en: "Keep Alive"))
                    }
                }

                HStack(spacing: ThemeSpacing.xs) {
                    Text(item.label)
                        .font(ThemeTypography.micro)
                        .foregroundStyle(ThemeColors.textSecondary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    if let path = item.primaryPath {
                        Text("•")
                            .font(ThemeTypography.micro)
                            .foregroundStyle(ThemeColors.textTertiary)

                        Text(path)
                            .font(ThemeTypography.micro)
                            .foregroundStyle(ThemeColors.textTertiary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
            }

            Spacer(minLength: ThemeSpacing.sm)

            statusBadge

            trailingControls
        }
        .padding(.horizontal, ThemeSpacing.sm)
        .padding(.vertical, ThemeSpacing.xs)
        .background {
            let shape = RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
            if isHovered {
                shape.fill(ThemeColors.bgSurfaceHover)
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous))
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
            if item.revealURL != nil {
                Button(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"), systemImage: "folder") {
                    onRevealInFinder()
                }
            }

            if item.isManageable {
                Button(
                    item.isEnabled
                        ? L10n.text("Wyłącz przy starcie", en: "Disable at Startup")
                        : L10n.text("Włącz przy starcie", en: "Enable at Startup"),
                    systemImage: item.isEnabled ? "pause.circle" : "play.circle"
                ) {
                    onToggleEnabled(!item.isEnabled)
                }

                Divider()

                Button(L10n.text("Przenieś plik .plist do Kosza", en: "Move .plist to Trash"), systemImage: "trash", role: .destructive) {
                    onRequestTrash()
                }
            } else {
                Button(L10n.text("Otwórz Ustawienia systemowe", en: "Open System Settings"), systemImage: "gearshape") {
                    onOpenSystemSettings()
                }
            }
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private var itemIcon: some View {
        if let appURL = item.appBundleURL {
            Image(nsImage: NSWorkspace.shared.icon(forFile: appURL.path))
                .resizable()
                .interpolation(.high)
                .frame(width: 28, height: 28)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                    .fill(ThemeColors.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                            .strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                    )
                    .frame(width: 28, height: 28)

                Image(systemName: item.category.systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(item.isEnabled ? ThemeColors.accentPurple : ThemeColors.textTertiary)
            }
        }
    }

    private var categoryBadge: some View {
        Text(item.category.shortBadgeTitle)
            .font(ThemeTypography.micro)
            .foregroundStyle(ThemeColors.textSecondary)
            .padding(.horizontal, ThemeSpacing.xs)
            .padding(.vertical, 2)
            .background(ThemeColors.bgElevated, in: .capsule)
            .overlay(Capsule().strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
    }

    private func metaBadge(_ title: String) -> some View {
        Text(title)
            .font(ThemeTypography.micro)
            .foregroundStyle(ThemeColors.accentCyan)
            .padding(.horizontal, ThemeSpacing.xs)
            .padding(.vertical, 2)
            .background(ThemeColors.accentCyan.opacity(0.12), in: .capsule)
    }

    private var statusBadge: some View {
        HStack(spacing: ThemeSpacing.xxs) {
            Circle()
                .fill(item.status.color)
                .frame(width: 6, height: 6)

            Text(item.status.label)
                .font(ThemeTypography.micro)
                .monospacedDigit()
                .foregroundStyle(item.status.color)
        }
        .padding(.horizontal, ThemeSpacing.xs)
        .padding(.vertical, ThemeSpacing.xxs)
        .background(item.status.color.opacity(0.12), in: .capsule)
    }

    private var trailingControls: some View {
        HStack(spacing: ThemeSpacing.xs) {
            if item.revealURL != nil {
                Button {
                    onRevealInFinder()
                } label: {
                    Image(systemName: "folder")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(ThemeColors.textSecondary)
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(CompactInteractiveButtonStyle(showsIdleBackground: false))
                .help(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"))
                .accessibilityLabel(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"))
            }

            if item.isManageable {
                Button {
                    onRequestTrash()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(ThemeColors.statusCritical)
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(CompactInteractiveButtonStyle(showsIdleBackground: false))
                .disabled(isBusy)
                .help(L10n.text("Przenieś do Kosza", en: "Move to Trash"))
                .accessibilityLabel(L10n.text("Przenieś do Kosza", en: "Move to Trash"))

                if isBusy {
                    ProgressView()
                        .controlSize(.small)
                        .frame(width: 38, height: 22)
                } else {
                    Toggle(isOn: Binding(
                        get: { item.isEnabled },
                        set: { newValue in
                            if newValue != item.isEnabled {
                                onToggleEnabled(newValue)
                            }
                        }
                    )) {
                        EmptyView()
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .labelsHidden()
                    .tint(ThemeColors.accentPurple)
                    .accessibilityLabel(
                        L10n.text("Przełącz autostart dla \(item.displayName)", en: "Toggle startup for \(item.displayName)")
                    )
                }
            } else {
                Button {
                    onOpenSystemSettings()
                } label: {
                    HStack(spacing: ThemeSpacing.xxs) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 10, weight: .semibold))
                        Text(L10n.text("System", en: "System"))
                            .font(ThemeTypography.micro)
                    }
                    .foregroundStyle(ThemeColors.textTertiary)
                    .padding(.horizontal, ThemeSpacing.xs)
                    .padding(.vertical, ThemeSpacing.xxs)
                }
                .buttonStyle(CompactInteractiveButtonStyle(showsIdleBackground: true))
                .help(L10n.text(
                    "Element systemowy — otwórz Ustawienia systemowe, aby nim zarządzać",
                    en: "System item — open System Settings to manage"
                ))
            }
        }
    }
}
