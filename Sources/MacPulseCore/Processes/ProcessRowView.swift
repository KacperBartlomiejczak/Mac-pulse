import AppKit
import SwiftUI

struct ProcessRowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    let process: ProcessEntry
    let isSelected: Bool
    let onSelect: () -> Void
    let onRevealInFinder: () -> Void
    let onTerminate: (ProcessTerminationMode) -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)

        HStack(spacing: ThemeSpacing.sm) {
            processIdentity
                .frame(minWidth: 220, maxWidth: .infinity, alignment: .leading)

            cpuColumn
                .frame(width: 80, alignment: .trailing)

            memoryColumn
                .frame(width: 88, alignment: .trailing)

            diskColumn
                .frame(width: 112, alignment: .trailing)

            networkColumn
                .frame(width: 128, alignment: .trailing)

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
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, onSelect)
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
                Label("Pokaż w Finderze", systemImage: "folder")
            }
            .disabled(process.executablePath == nil)

            Divider()

            Button(role: .destructive) {
                onTerminate(.graceful)
            } label: {
                Label("Zakończ proces", systemImage: "xmark.circle")
            }

            Button(role: .destructive) {
                onTerminate(.force)
            } label: {
                Label("Wymuś zakończenie", systemImage: "bolt.slash.circle")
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

                    if process.isApplication {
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
        if let nsImage = ProcessIconCache.shared.icon(for: process.executablePath) {
            Image(nsImage: nsImage)
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: 24, height: 24)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                    .fill(ThemeColors.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                            .strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                    )
                Image(systemName: process.isApplication ? "app.fill" : "terminal.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ThemeColors.textSecondary)
            }
            .frame(width: 24, height: 24)
        }
    }

    private var cpuColumn: some View {
        Text(ByteFormatter.formatUnclampedPercent(process.cpuPercent))
            .font(ThemeTypography.rowValue)
            .monospacedDigit()
            .foregroundStyle(cpuColor)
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
                        .foregroundStyle(ThemeColors.accentPurple)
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
            .buttonStyle(.plain)
            .disabled(process.executablePath == nil)
            .accessibilityLabel("Pokaż w Finderze")
            .help("Pokaż w Finderze")

            Button {
                onTerminate(.graceful)
            } label: {
                Image(systemName: "xmark.circle")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ThemeColors.statusCritical)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Zakończ proces")
            .help("Zakończ proces")
        }
        .opacity(isHovered || isSelected ? 1 : 0)
        .allowsHitTesting(isHovered || isSelected)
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
}
