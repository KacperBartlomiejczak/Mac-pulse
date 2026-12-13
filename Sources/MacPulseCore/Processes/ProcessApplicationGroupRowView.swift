import AppKit
import SwiftUI

struct ProcessApplicationGroupRowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    let group: ProcessApplicationGroup
    let isExpanded: Bool
    let selectedProcessID: pid_t?
    let onToggleExpand: () -> Void
    let onSelectProcess: (pid_t) -> Void
    let onRevealInFinder: (ProcessEntry) -> Void
    let onTerminate: (ProcessEntry, ProcessTerminationMode) -> Void

    private var isGroupSelected: Bool {
        selectedProcessID == group.mainProcess.pid
    }

    var body: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
            groupHeaderRow

            if isExpanded && group.hasSubprocesses {
                expandedSubprocessList
            }
        }
    }

    // MARK: - Main Application Row

    private var groupHeaderRow: some View {
        let shape = RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)

        return HStack(spacing: ThemeSpacing.sm) {
            applicationIdentity
                .frame(minWidth: 200, maxWidth: .infinity, alignment: .leading)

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
            if isGroupSelected {
                shape
                    .fill(ThemeColors.brandGradient.opacity(0.18))
                    .overlay(shape.strokeBorder(ThemeColors.borderAccent, lineWidth: 1))
            } else if isHovered {
                shape.fill(ThemeColors.bgSurfaceHover)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onSelectProcess(group.mainProcess.pid)
            if group.hasSubprocesses {
                performToggle()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isGroupSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(
            group.hasSubprocesses
                ? (isExpanded
                    ? L10n.text("Kliknij, aby zwinąć podprocesy", en: "Click to collapse subprocesses")
                    : L10n.text("Kliknij, aby rozwinąć podprocesy", en: "Click to expand subprocesses"))
                : L10n.text("Kliknij, aby zaznaczyć aplikację", en: "Click to select application")
        )
        .accessibilityAction(.default) {
            onSelectProcess(group.mainProcess.pid)
            if group.hasSubprocesses {
                performToggle()
            }
        }
        .accessibilityAction(named: isExpanded ? L10n.text("Zwiń podprocesy", en: "Collapse Subprocesses") : L10n.text("Rozwiń podprocesy", en: "Expand Subprocesses")) {
            if group.hasSubprocesses {
                performToggle()
            }
        }
        .accessibilityAction(named: L10n.text("Pokaż w Finderze", en: "Reveal in Finder")) {
            if group.mainProcess.executablePath != nil {
                onRevealInFinder(group.mainProcess)
            }
        }
        .accessibilityAction(named: L10n.text("Zakończ aplikację", en: "Quit App")) {
            onTerminate(group.mainProcess, .graceful)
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
            if group.hasSubprocesses {
                Button {
                    performToggle()
                } label: {
                    Label(
                        isExpanded
                            ? L10n.text("Zwiń podprocesy", en: "Collapse Subprocesses")
                            : L10n.text("Rozwiń podprocesy (\(group.totalProcessCount))", en: "Expand Subprocesses (\(group.totalProcessCount))"),
                        systemImage: isExpanded ? "chevron.up" : "chevron.down"
                    )
                }

                Divider()
            }

            Button {
                onRevealInFinder(group.mainProcess)
            } label: {
                Label(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"), systemImage: "folder")
            }
            .disabled(group.mainProcess.executablePath == nil)

            Divider()

            Button(role: .destructive) {
                onTerminate(group.mainProcess, .graceful)
            } label: {
                Label(L10n.text("Zakończ aplikację", en: "Quit App"), systemImage: "xmark.circle")
            }

            Button(role: .destructive) {
                onTerminate(group.mainProcess, .force)
            } label: {
                Label(L10n.text("Wymuś zakończenie", en: "Force Quit"), systemImage: "bolt.slash.circle")
            }
        }
    }

    // MARK: - Expanded Subprocesses

    private var expandedSubprocessList: some View {
        HStack(alignment: .top, spacing: ThemeSpacing.xs) {
            Rectangle()
                .fill(ThemeColors.borderAccent)
                .frame(width: 2)
                .padding(.leading, ThemeSpacing.md)
                .padding(.vertical, ThemeSpacing.xxs)

            VStack(spacing: ThemeSpacing.xxs) {
                ProcessRowView(
                    process: group.mainProcess,
                    isSelected: selectedProcessID == group.mainProcess.pid,
                    isSubprocess: true,
                    customBadgeText: L10n.text("Główny", en: "Main"),
                    onSelect: { onSelectProcess(group.mainProcess.pid) },
                    onRevealInFinder: { onRevealInFinder(group.mainProcess) },
                    onTerminate: { mode in onTerminate(group.mainProcess, mode) }
                )

                ForEach(group.subprocesses) { subprocess in
                    ProcessRowView(
                        process: subprocess,
                        isSelected: selectedProcessID == subprocess.pid,
                        isSubprocess: true,
                        onSelect: { onSelectProcess(subprocess.pid) },
                        onRevealInFinder: { onRevealInFinder(subprocess) },
                        onTerminate: { mode in onTerminate(subprocess, mode) }
                    )
                }
            }
        }
    }

    // MARK: - Identity & Columns

    private var applicationIdentity: some View {
        HStack(spacing: ThemeSpacing.xs) {
            if group.hasSubprocesses {
                Button {
                    performToggle()
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(isExpanded ? ThemeColors.accentPurple : ThemeColors.textSecondary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(CompactInteractiveButtonStyle())
                .accessibilityLabel(
                    isExpanded
                        ? L10n.text("Zwiń podprocesy \(group.mainProcess.name)", en: "Collapse subprocesses of \(group.mainProcess.name)")
                        : L10n.text("Rozwiń podprocesy \(group.mainProcess.name)", en: "Expand subprocesses of \(group.mainProcess.name)")
                )
                .help(isExpanded ? L10n.text("Zwiń podprocesy", en: "Collapse Subprocesses") : L10n.text("Rozwiń podprocesy", en: "Expand Subprocesses"))
            } else {
                Color.clear
                    .frame(width: 24, height: 24)
            }

            applicationIcon

            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                HStack(spacing: ThemeSpacing.xs) {
                    Text(group.mainProcess.name)
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)
                        .lineLimit(1)

                    if group.hasSubprocesses {
                        Text("\(group.totalProcessCount)")
                            .font(ThemeTypography.micro)
                            .monospacedDigit()
                            .foregroundStyle(isExpanded ? ThemeColors.textPrimary : ThemeColors.accentCyan)
                            .padding(.horizontal, ThemeSpacing.xs)
                            .padding(.vertical, ThemeSpacing.xxs)
                            .background(
                                Capsule()
                                    .fill(
                                        isExpanded
                                            ? ThemeColors.accentPurple.opacity(0.28)
                                            : ThemeColors.accentCyan.opacity(0.14)
                                    )
                            )
                    }
                }

                HStack(spacing: ThemeSpacing.xs) {
                    Text("PID \(group.mainProcess.pid)")
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textTertiary)

                    if group.hasSubprocesses {
                        Text("•")
                            .font(ThemeTypography.micro)
                            .foregroundStyle(ThemeColors.textTertiary)

                        Text("\(group.subprocesses.count) \(subprocessCountLabel(group.subprocesses.count))")
                            .font(ThemeTypography.micro)
                            .monospacedDigit()
                            .foregroundStyle(ThemeColors.textSecondary)
                    } else if let path = group.mainProcess.executablePath {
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
    private var applicationIcon: some View {
        if let nsImage = ProcessIconCache.shared.icon(for: group.mainProcess.executablePath) {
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
                Image(systemName: "app.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(ThemeColors.accentPurple)
            }
            .frame(width: 24, height: 24)
        }
    }

    private var cpuColumn: some View {
        Text(ByteFormatter.formatUnclampedPercent(group.totalCPUPercent))
            .font(ThemeTypography.rowValue)
            .monospacedDigit()
            .foregroundStyle(cpuColor)
    }

    private var energyColumn: some View {
        Text(String(format: "%.1f", group.totalEnergyImpact))
            .font(ThemeTypography.rowValue)
            .monospacedDigit()
            .foregroundStyle(energyColor)
    }

    private var memoryColumn: some View {
        Text(ByteFormatter.formatBytes(group.totalMemoryBytes))
            .font(ThemeTypography.rowValue)
            .monospacedDigit()
            .foregroundStyle(memoryColor)
    }

    private var diskColumn: some View {
        Group {
            if group.totalDiskBytesPerSecond > 0 {
                Text(ByteFormatter.formatRate(group.totalDiskBytesPerSecond))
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
            if group.totalNetworkBytesPerSecond > 0 {
                VStack(alignment: .trailing, spacing: ThemeSpacing.xxs) {
                    Text("↓ \(ByteFormatter.formatRate(group.totalNetworkDownloadBytesPerSecond))")
                        .foregroundStyle(ThemeColors.accentCyan)
                    Text("↑ \(ByteFormatter.formatRate(group.totalNetworkUploadBytesPerSecond))")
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
                onRevealInFinder(group.mainProcess)
            } label: {
                Image(systemName: "folder")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ThemeColors.textSecondary)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(CompactInteractiveButtonStyle())
            .disabled(group.mainProcess.executablePath == nil)
            .accessibilityLabel(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"))
            .help(L10n.text("Pokaż w Finderze", en: "Reveal in Finder"))

            Button {
                onTerminate(group.mainProcess, .graceful)
            } label: {
                Image(systemName: "xmark.circle")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(ThemeColors.statusCritical)
                    .frame(width: 24, height: 24)
            }
            .buttonStyle(CompactInteractiveButtonStyle())
            .accessibilityLabel(L10n.text("Zakończ aplikację", en: "Quit App"))
            .help(L10n.text("Zakończ aplikację", en: "Quit App"))
        }
        .opacity(isHovered || isGroupSelected ? 1 : 0)
        .allowsHitTesting(isHovered || isGroupSelected)
        .accessibilityHidden(!(isHovered || isGroupSelected))
    }

    private var cpuColor: Color {
        if group.totalCPUPercent >= 80 {
            return ThemeColors.statusCritical
        } else if group.totalCPUPercent >= 50 {
            return ThemeColors.statusElevated
        } else if group.totalCPUPercent >= 5 {
            return ThemeColors.textPrimary
        } else {
            return ThemeColors.textSecondary
        }
    }

    private var memoryColor: Color {
        if group.totalMemoryBytes >= 2 * 1_073_741_824 {
            return ThemeColors.statusCritical
        } else if group.totalMemoryBytes >= 512 * 1_048_576 {
            return ThemeColors.statusElevated
        } else {
            return ThemeColors.textPrimary
        }
    }

    private var energyColor: Color {
        if group.totalEnergyImpact >= 50 {
            return ThemeColors.statusCritical
        } else if group.totalEnergyImpact >= 20 {
            return ThemeColors.statusElevated
        } else if group.totalEnergyImpact >= 1 {
            return ThemeColors.textPrimary
        } else if group.totalEnergyImpact >= 0.05 {
            return ThemeColors.textSecondary
        } else {
            return ThemeColors.textTertiary
        }
    }

    private func subprocessCountLabel(_ count: Int) -> String {
        if AppLanguage.current == .english {
            return count == 1 ? "subprocess" : "subprocesses"
        }
        if count == 1 {
            return "podproces"
        }
        let mod10 = count % 10
        let mod100 = count % 100
        if (2...4).contains(mod10) && !(12...14).contains(mod100) {
            return "podprocesy"
        }
        return "podprocesów"
    }

    private func performToggle() {
        if reduceMotion {
            onToggleExpand()
        } else {
            withAnimation(.spring(duration: 0.3, bounce: 0.15)) {
                onToggleExpand()
            }
        }
    }
}
