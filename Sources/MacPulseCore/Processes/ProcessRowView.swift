import AppKit
import SwiftUI

struct ProcessRowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    let process: ProcessEntry
    let isSelected: Bool
    let isSubprocess: Bool
    let customBadgeText: String?
    let onSelect: () -> Void
    let onRevealInFinder: () -> Void
    let onTerminate: (ProcessTerminationMode) -> Void

    init(
        process: ProcessEntry,
        isSelected: Bool,
        isSubprocess: Bool = false,
        customBadgeText: String? = nil,
        onSelect: @escaping () -> Void,
        onRevealInFinder: @escaping () -> Void,
        onTerminate: @escaping (ProcessTerminationMode) -> Void
    ) {
        self.process = process
        self.isSelected = isSelected
        self.isSubprocess = isSubprocess
        self.customBadgeText = customBadgeText
        self.onSelect = onSelect
        self.onRevealInFinder = onRevealInFinder
        self.onTerminate = onTerminate
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)

        HStack(spacing: ThemeSpacing.sm) {
            processIdentity
                .frame(minWidth: isSubprocess ? 176 : 200, maxWidth: .infinity, alignment: .leading)

            cpuColumn
                .frame(width: 72, alignment: .trailing)

            energyColumn
                .frame(width: 90, alignment: .trailing)

            memoryColumn
                .frame(width: 84, alignment: .trailing)

            diskColumn
                .frame(width: 104, alignment: .trailing)

            networkColumn
                .frame(width: 120, alignment: .trailing)

            actionsColumn
                .frame(width: 64, alignment: .trailing)
        }
        .padding(.horizontal, ThemeSpacing.sm)
        .padding(.vertical, ThemeSpacing.xs)
        .background {
            if isSelected {
                shape
                    .fill(ThemeColors.brandGradient.opacity(0.18))
                    .overlay(shape.strokeBorder(ThemeColors.borderAccent, lineWidth: 1))
            } else if isHovered {
                shape.fill(ThemeColors.bgSurfaceHover)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(process.name), PID \(process.pid), CPU \(ByteFormatter.formatUnclampedPercent(process.cpuPercent)), \(L10n.text("Energia", en: "Energy")) \(String(format: "%.1f", process.energyImpact)), RAM \(ByteFormatter.formatBytes(process.memoryBytes))")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, onSelect)
        .accessibilityAction(named: L10n.text("Pokaż w Finderze", en: "Reveal in Finder")) {
            if process.executablePath != nil {
                onRevealInFinder()
            }
        }
        .accessibilityAction(named: L10n.text("Zakończ proces", en: "Quit Process")) {
            onTerminate(.graceful)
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
            Button {
                onRevealInFinder()
            } label: {
                Label(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"), systemImage: "folder")
            }
            .disabled(process.executablePath == nil)

            Divider()

            Button(role: .destructive) {
                onTerminate(.graceful)
            } label: {
                Label(L10n.text("Zakończ proces", en: "Quit Process"), systemImage: "xmark.circle")
            }

            Button(role: .destructive) {
                onTerminate(.force)
            } label: {
                Label(L10n.text("Wymuś zakończenie", en: "Force Quit"), systemImage: "bolt.slash.circle")
            }
        }
    }

    private var processIdentity: some View {
        HStack(spacing: ThemeSpacing.sm) {
            processIcon

            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                HStack(spacing: ThemeSpacing.xs) {
                    Text(process.name)
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)
                        .lineLimit(1)

                    if let badge = customBadgeText {
                        Text(badge)
                            .font(ThemeTypography.micro)
                            .foregroundStyle(ThemeColors.textPrimary)
                            .padding(.horizontal, ThemeSpacing.xs)
                            .padding(.vertical, ThemeSpacing.xxs)
                            .background(
                                Capsule()
                                    .fill(ThemeColors.accentPurple.opacity(0.28))
                            )
                    } else if process.isApplication && !isSubprocess {
                        Text("App")
                            .font(ThemeTypography.micro)
                            .foregroundStyle(ThemeColors.accentCyan)
                            .padding(.horizontal, ThemeSpacing.xs)
                            .padding(.vertical, ThemeSpacing.xxs)
                            .background(
                                Capsule()
                                    .fill(ThemeColors.accentCyan.opacity(0.14))
                            )
                    }
                }

                HStack(spacing: ThemeSpacing.xs) {
                    Text("PID \(process.pid)")
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textTertiary)

                    if let path = process.executablePath {
                        Text("•")
                            .font(ThemeTypography.micro)
                            .foregroundStyle(ThemeColors.textTertiary)

                        Text(path)
                            .font(ThemeTypography.micro)
                            .foregroundStyle(ThemeColors.textSecondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var processIcon: some View {
        let iconSize: CGFloat = isSubprocess ? 20 : 24
        if let nsImage = ProcessIconCache.shared.icon(for: process.executablePath) {
            Image(nsImage: nsImage)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: iconSize, height: iconSize)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                    .fill(ThemeColors.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                            .strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                    )
                Image(systemName: process.isApplication ? "app.fill" : "terminal.fill")
                    .font(.system(size: isSubprocess ? 10 : 12, weight: .semibold))
                    .foregroundStyle(ThemeColors.textSecondary)
            }
            .frame(width: iconSize, height: iconSize)
        }
    }

    private var cpuColumn: some View {
        Text(ByteFormatter.formatUnclampedPercent(process.cpuPercent))
            .font(ThemeTypography.rowValue)
            .monospacedDigit()
            .foregroundStyle(cpuColor)
    }

    private var energyColumn: some View {
        Text(String(format: "%.1f", process.energyImpact))
            .font(ThemeTypography.rowValue)
            .monospacedDigit()
            .foregroundStyle(energyColor)
    }

    private var memoryColumn: some View {
        Text(ByteFormatter.formatBytes(process.memoryBytes))
            .font(ThemeTypography.rowValue)
            .monospacedDigit()
            .foregroundStyle(memoryColor)
    }

    private var diskColumn: some View {
        Group {
            if process.totalDiskBytesPerSecond > 0 {
                Text(ByteFormatter.formatRate(process.totalDiskBytesPerSecond))
                    .foregroundStyle(ThemeColors.textPrimary)
            } else {
                Text("0 B/s")
                    .foregroundStyle(ThemeColors.textTertiary)
            }
        }
        .font(ThemeTypography.rowValue)
        .monospacedDigit()
    }

    private var networkColumn: some View {
        Group {
            if process.totalNetworkBytesPerSecond > 0 {
                VStack(alignment: .trailing, spacing: ThemeSpacing.xxs) {
                    Text("↓ \(ByteFormatter.formatRate(process.networkDownloadBytesPerSecond))")
                        .foregroundStyle(ThemeColors.accentCyan)
                    Text("↑ \(ByteFormatter.formatRate(process.networkUploadBytesPerSecond))")
                        .foregroundStyle(ThemeColors.textPrimary)
                }
                .font(ThemeTypography.micro)
            } else {
                Text("0 B/s")
                    .font(ThemeTypography.rowValue)
                    .foregroundStyle(ThemeColors.textTertiary)
            }
        }
        .monospacedDigit()
    }

    private var actionsColumn: some View {
        HStack(spacing: ThemeSpacing.xs) {
            Button {
                onRevealInFinder()
            } label: {
                Image(systemName: "folder")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ThemeColors.textSecondary)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(CompactInteractiveButtonStyle())
            .disabled(process.executablePath == nil)
            .accessibilityLabel(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"))
            .help(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"))

            Button {
                onTerminate(.graceful)
            } label: {
                Image(systemName: "xmark.circle")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ThemeColors.statusCritical)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(CompactInteractiveButtonStyle())
            .accessibilityLabel(L10n.text("Zakończ proces", en: "Quit Process"))
            .help(L10n.text("Zakończ proces", en: "Quit Process"))
        }
        .opacity(isHovered || isSelected ? 1 : 0)
        .allowsHitTesting(isHovered || isSelected)
        .accessibilityHidden(!(isHovered || isSelected))
    }

    private var cpuColor: Color {
        if process.cpuPercent >= 80 {
            return ThemeColors.statusCritical
        } else if process.cpuPercent >= 50 {
            return ThemeColors.statusElevated
        } else if process.cpuPercent >= 5 {
            return ThemeColors.textPrimary
        } else {
            return ThemeColors.textSecondary
        }
    }

    private var memoryColor: Color {
        if process.memoryBytes >= 2 * 1_073_741_824 {
            return ThemeColors.statusCritical
        } else if process.memoryBytes >= 512 * 1_048_576 {
            return ThemeColors.statusElevated
        } else {
            return ThemeColors.textPrimary
        }
    }

    private var energyColor: Color {
        if process.energyImpact >= 50 {
            return ThemeColors.statusCritical
        } else if process.energyImpact >= 20 {
            return ThemeColors.statusElevated
        } else if process.energyImpact >= 1 {
            return ThemeColors.textPrimary
        } else if process.energyImpact >= 0.05 {
            return ThemeColors.textSecondary
        } else {
            return ThemeColors.textTertiary
        }
    }
}
