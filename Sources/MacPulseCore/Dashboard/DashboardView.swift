import SwiftUI

public struct DashboardView: View {
    @Bindable private var viewModel: DashboardViewModel

    private let gridColumns = [
        GridItem(.flexible(), spacing: ThemeSpacing.md),
        GridItem(.flexible(), spacing: ThemeSpacing.md)
    ]

    public init(viewModel: DashboardViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
                headerSection

                LazyVGrid(columns: gridColumns, spacing: ThemeSpacing.md) {
                    cpuCard
                    memoryCard
                    diskCard
                    networkCard
                    gpuCard
                    batteryThermalCard
                }

                HStack(alignment: .top, spacing: ThemeSpacing.md) {
                    perCoreCard
                    memoryBreakdownCard
                }

                ThermalSensorsCardView(thermal: snapshot.thermal)
            }
            .padding(ThemeSpacing.xl)
        }
        .background(ThemeColors.bgCanvas)
    }

    private var snapshot: SystemSnapshot {
        viewModel.latestSnapshot ?? SystemSnapshot(
            cpu: .zero,
            memory: .zero,
            disk: .zero,
            network: .zero
        )
    }

    private var headerSection: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(L10n.text("Dashboard", en: "Dashboard"))
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(L10n.text(
                    "Podgląd zużycia zasobów MacBooka w czasie rzeczywistym",
                    en: "Real-time MacBook resource monitoring"
                ))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            HStack(spacing: ThemeSpacing.xs) {
                Circle()
                    .fill(viewModel.isMonitoring ? ThemeColors.statusOptimal : ThemeColors.textTertiary)
                    .frame(width: 8, height: 8)
                    .accessibilityHidden(true)
                Text(
                    viewModel.isMonitoring
                        ? L10n.text("Na żywo • 1 s", en: "Live • 1 s")
                        : L10n.text("Wstrzymano", en: "Paused")
                )
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
            }
            .padding(.horizontal, ThemeSpacing.sm)
            .padding(.vertical, ThemeSpacing.xs)
            .background(
                Capsule()
                    .fill(ThemeColors.bgElevated)
                    .overlay(Capsule().strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
            )
            .accessibilityElement(children: .combine)

            Button {
                viewModel.toggleMonitoring()
            } label: {
                Label(
                    viewModel.isMonitoring
                        ? L10n.text("Pauza", en: "Pause")
                        : L10n.text("Wznów", en: "Resume"),
                    systemImage: viewModel.isMonitoring ? "pause.fill" : "play.fill"
                )
            }
            .buttonStyle(GamingButtonStyle(variant: .primary))
        }
    }

    private var cpuCard: some View {
        MetricCardView(
            title: L10n.text("Procesor (CPU)", en: "Processor (CPU)"),
            systemImage: "cpu",
            primaryValue: ByteFormatter.formatPercent(snapshot.cpu.totalUsagePercent),
            subtitle: L10n.text("\(snapshot.cpu.coreCount) rdzeni", en: "\(snapshot.cpu.coreCount) cores"),
            loadLevel: snapshot.cpu.loadLevel,
            progress: snapshot.cpu.totalUsagePercent / 100.0,
            sparklineValues: viewModel.cpuHistory,
            sparklineDomain: 0...100,
            details: [
                MetricDetailItem(label: L10n.text("Użytkownik", en: "User"), value: ByteFormatter.formatPercent(snapshot.cpu.userPercent)),
                MetricDetailItem(label: L10n.text("System", en: "System"), value: ByteFormatter.formatPercent(snapshot.cpu.systemPercent)),
                MetricDetailItem(label: L10n.text("Bezczynny", en: "Idle"), value: ByteFormatter.formatPercent(snapshot.cpu.idlePercent))
            ]
        )
    }

    private var memoryCard: some View {
        MetricCardView(
            title: L10n.text("Pamięć (RAM)", en: "Memory (RAM)"),
            systemImage: "memorychip",
            primaryValue: ByteFormatter.formatBytes(snapshot.memory.usedBytes),
            subtitle: L10n.text("z \(ByteFormatter.formatBytes(snapshot.memory.totalBytes))", en: "of \(ByteFormatter.formatBytes(snapshot.memory.totalBytes))"),
            loadLevel: snapshot.memory.loadLevel,
            progress: snapshot.memory.usagePercent / 100.0,
            sparklineValues: viewModel.memoryHistory,
            sparklineDomain: 0...100,
            details: [
                MetricDetailItem(label: L10n.text("Użycie", en: "Usage"), value: ByteFormatter.formatPercent(snapshot.memory.usagePercent)),
                MetricDetailItem(label: L10n.text("Skompresowana", en: "Compressed"), value: ByteFormatter.formatBytes(snapshot.memory.compressedBytes)),
                MetricDetailItem(label: L10n.text("Wolna", en: "Free"), value: ByteFormatter.formatBytes(snapshot.memory.freeBytes))
            ]
        )
    }

    private var diskCard: some View {
        let maxDiskMB = max(viewModel.diskThroughputHistoryMB.max() ?? 10, 10)
        return MetricCardView(
            title: L10n.text("Dysk (SSD)", en: "Disk (SSD)"),
            systemImage: "internaldrive",
            primaryValue: ByteFormatter.formatBytes(snapshot.disk.usedBytes),
            subtitle: L10n.text("wolne \(ByteFormatter.formatBytes(snapshot.disk.freeBytes))", en: "free \(ByteFormatter.formatBytes(snapshot.disk.freeBytes))"),
            loadLevel: snapshot.disk.loadLevel,
            progress: snapshot.disk.usagePercent / 100.0,
            sparklineValues: viewModel.diskThroughputHistoryMB,
            sparklineDomain: 0...(maxDiskMB * 1.15),
            details: [
                MetricDetailItem(label: L10n.text("Odczyt", en: "Read"), value: ByteFormatter.formatRate(snapshot.disk.readBytesPerSecond)),
                MetricDetailItem(label: L10n.text("Zapis", en: "Write"), value: ByteFormatter.formatRate(snapshot.disk.writeBytesPerSecond)),
                MetricDetailItem(label: L10n.text("Zajętość", en: "Used"), value: ByteFormatter.formatPercent(snapshot.disk.usagePercent, decimals: 0))
            ]
        )
    }

    private var networkCard: some View {
        let maxNetMB = max(viewModel.networkThroughputHistoryMB.max() ?? 5, 5)
        return MetricCardView(
            title: L10n.text("Sieć / Internet", en: "Network"),
            systemImage: "network",
            primaryValue: ByteFormatter.formatRate(snapshot.network.downloadBytesPerSecond),
            subtitle: "↑ \(ByteFormatter.formatRate(snapshot.network.uploadBytesPerSecond))",
            loadLevel: nil,
            progress: nil,
            sparklineValues: viewModel.networkThroughputHistoryMB,
            sparklineDomain: 0...(maxNetMB * 1.15),
            details: [
                MetricDetailItem(label: L10n.text("Pobrano", en: "Downloaded"), value: ByteFormatter.formatBytes(snapshot.network.totalReceivedBytes)),
                MetricDetailItem(label: L10n.text("Wysłano", en: "Uploaded"), value: ByteFormatter.formatBytes(snapshot.network.totalSentBytes)),
                MetricDetailItem(label: L10n.text("Łącznie/s", en: "Total/s"), value: ByteFormatter.formatRate(snapshot.network.totalThroughputBytesPerSecond))
            ]
        )
    }

    private var gpuCard: some View {
        MetricCardView(
            title: L10n.text("Grafika (GPU)", en: "Graphics (GPU)"),
            systemImage: "display",
            primaryValue: ByteFormatter.formatPercent(snapshot.gpu.utilizationPercent),
            subtitle: snapshot.gpu.deviceName,
            loadLevel: snapshot.gpu.loadLevel,
            progress: snapshot.gpu.utilizationPercent / 100.0,
            sparklineValues: viewModel.gpuHistory,
            sparklineDomain: 0...100,
            details: [
                MetricDetailItem(label: L10n.text("Pamięć GPU", en: "GPU Memory"), value: ByteFormatter.formatBytes(snapshot.gpu.allocatedMemoryBytes)),
                MetricDetailItem(label: L10n.text("Limit", en: "Max Budget"), value: ByteFormatter.formatBytes(snapshot.gpu.totalMemoryBytes)),
                MetricDetailItem(label: L10n.text("Udział VRAM", en: "VRAM Share"), value: ByteFormatter.formatPercent(snapshot.gpu.memoryUsagePercent, decimals: 0))
            ]
        )
    }

    private var batteryThermalCard: some View {
        BatteryThermalCardView(
            battery: snapshot.battery,
            thermal: snapshot.thermal
        )
    }

    private var perCoreCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                Text(L10n.text("OBCIĄŻENIE RDZENI CPU", en: "CPU CORE UTILIZATION"))
                    .font(ThemeTypography.cardHeader)
                    .tracking(0.5)
                    .foregroundStyle(ThemeColors.textSecondary)

                if snapshot.cpu.perCoreUsagePercent.isEmpty {
                    Text(L10n.text("Zbieranie danych o rdzeniach...", en: "Collecting core metrics..."))
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, ThemeSpacing.md)
                } else {
                    let coreColumns = [
                        GridItem(.flexible(), spacing: ThemeSpacing.sm),
                        GridItem(.flexible(), spacing: ThemeSpacing.sm)
                    ]
                    LazyVGrid(columns: coreColumns, spacing: ThemeSpacing.xs) {
                        ForEach(Array(snapshot.cpu.perCoreUsagePercent.enumerated()), id: \.offset) { index, load in
                            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                                HStack {
                                    Text(L10n.text("Rdzeń \(index + 1)", en: "Core \(index + 1)"))
                                        .font(ThemeTypography.micro)
                                        .monospacedDigit()
                                        .foregroundStyle(ThemeColors.textSecondary)
                                    Spacer()
                                    Text(ByteFormatter.formatPercent(load, decimals: 0))
                                        .font(ThemeTypography.micro)
                                        .monospacedDigit()
                                        .foregroundStyle(ThemeColors.textPrimary)
                                }
                                GradientProgressBar(progress: load / 100.0, height: 4)
                                    .accessibilityHidden(true)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var memoryBreakdownCard: some View {
        let pressureColor = semanticColor(for: snapshot.memory.pressureLevel.loadLevel)
        return GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                HStack(spacing: ThemeSpacing.xs) {
                    Text(L10n.text("STRUKTURA PAMIĘCI RAM", en: "MEMORY BREAKDOWN"))
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textSecondary)

                    Spacer()

                    HStack(spacing: ThemeSpacing.xxs) {
                        Circle()
                            .fill(pressureColor)
                            .frame(width: 8, height: 8)
                            .accessibilityHidden(true)
                        Text(L10n.text(
                            "Presja: \(snapshot.memory.pressureLevel.title)",
                            en: "Pressure: \(snapshot.memory.pressureLevel.title)"
                        ))
                            .font(ThemeTypography.micro)
                            .foregroundStyle(pressureColor)
                    }
                    .padding(.horizontal, ThemeSpacing.xs)
                    .padding(.vertical, ThemeSpacing.xxs)
                    .background(
                        Capsule()
                            .fill(pressureColor.opacity(0.14))
                    )
                    .accessibilityElement(children: .combine)
                }

                memoryRow(
                    label: L10n.text("Aktywna (Active)", en: "Active"),
                    bytes: snapshot.memory.activeBytes,
                    total: snapshot.memory.totalBytes
                )
                memoryRow(
                    label: L10n.text("Zablokowana (Wired)", en: "Wired"),
                    bytes: snapshot.memory.wiredBytes,
                    total: snapshot.memory.totalBytes
                )
                memoryRow(
                    label: L10n.text("Skompresowana", en: "Compressed"),
                    bytes: snapshot.memory.compressedBytes,
                    total: snapshot.memory.totalBytes
                )
                memoryRow(
                    label: L10n.text("Dostępna", en: "Available"),
                    bytes: snapshot.memory.freeBytes,
                    total: snapshot.memory.totalBytes
                )
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func memoryRow(label: String, bytes: UInt64, total: UInt64) -> some View {
        let ratio = total > 0 ? Double(bytes) / Double(total) : 0
        return VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
            HStack {
                Text(label)
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                Spacer()
                Text(ByteFormatter.formatBytes(bytes))
                    .font(ThemeTypography.rowPrimary)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
            }
            GradientProgressBar(progress: ratio, height: 4)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    private func semanticColor(for level: ResourceLoadLevel) -> Color {
        switch level {
        case .optimal:
            return ThemeColors.statusOptimal
        case .elevated:
            return ThemeColors.statusElevated
        case .critical:
            return ThemeColors.statusCritical
        }
    }
}
