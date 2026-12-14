import AppKit
import SwiftUI

/// Wiersz pliku na liście duplikatów lub starych plików.
struct DuplicateFileRowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    let file: ScannedFile
    let rootURL: URL
    let isSelected: Bool
    /// Etykieta obok nazwy (np. „Oryginał”); `nil` gdy brak.
    let badge: String?
    /// Drugi wiersz: data, którą warto pokazać użytkownikowi.
    let detail: String
    let onToggle: () -> Void
    let onQuickLook: () -> Void
    let onReveal: () -> Void

    var body: some View {
        HStack(spacing: ThemeSpacing.sm) {
            Toggle(isOn: Binding(get: { isSelected }, set: { _ in onToggle() })) {
                EmptyView()
            }
            .toggleStyle(.checkbox)
            .tint(ThemeColors.accentPurple)
            .labelsHidden()
            .accessibilityLabel(file.name)

            Image(nsImage: NSWorkspace.shared.icon(forFile: file.url.path))
                .resizable()
                .interpolation(.high)
                .frame(width: 20, height: 20)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: ThemeSpacing.xs) {
                    Text(file.name)
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    if let badge {
                        Text(badge)
                            .font(ThemeTypography.micro)
                            .foregroundStyle(ThemeColors.accentCyan)
                            .padding(.horizontal, ThemeSpacing.xs)
                            .padding(.vertical, 2)
                            .background {
                                Capsule()
                                    .fill(ThemeColors.accentCyan.opacity(0.12))
                                    .overlay(Capsule().strokeBorder(ThemeColors.accentCyan.opacity(0.35), lineWidth: 1))
                            }
                    }
                }

                Text("\(relativePath) • \(detail)")
                    .font(ThemeTypography.micro)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: ThemeSpacing.xs)

            Text(ByteFormatter.formatBytes(file.sizeBytes))
                .font(ThemeTypography.rowValue)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textSecondary)

            HStack(spacing: 2) {
                iconButton("eye", help: L10n.text("Szybki podgląd (Quick Look)", en: "Quick Look"), action: onQuickLook)
                iconButton("magnifyingglass", help: L10n.text("Pokaż w Finderze", en: "Reveal in Finder"), action: onReveal)
            }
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

    /// Ścieżka folderu względem skanowanego katalogu (np. „~/Pobrane”).
    private var relativePath: String {
        let folder = file.url.deletingLastPathComponent().path
        let root = rootURL.path
        if folder == root { return rootURL.lastPathComponent }
        if folder.hasPrefix(root + "/") {
            return rootURL.lastPathComponent + "/" + folder.dropFirst(root.count + 1)
        }
        return (folder as NSString).abbreviatingWithTildeInPath
    }

    private func iconButton(_ systemImage: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(ThemeColors.textSecondary)
                .frame(width: 24, height: 24)
        }
        .buttonStyle(CompactInteractiveButtonStyle())
        .help(help)
        .accessibilityLabel(help)
    }
}
