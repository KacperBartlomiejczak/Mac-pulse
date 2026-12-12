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
                }

                HStack(alignment: .top, spacing: ThemeSpacing.md) {
                    perCoreCard
                    memoryBreakdownCard
                }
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
                Text("Dashboard")
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text("Podgląd zużycia zasobów MacBooka w czasie rzeczywistym")
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            HStack(spacing: ThemeSpacing.xs) {
                Circle()
                    .fill(viewModel.isMonitoring ? ThemeColors.statusOptimal : ThemeColors.textTertiary)
                    .frame(width: 8, height: 8)
                Text(viewModel.isMonitoring ? "Na żywo • 1 s" : "Wstrzymano")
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

            Button {
                viewModel.toggleMonitoring()
            } label: {
                Label(
                    viewModel.isMonitoring ? "Pauza" : "Wznów",
                    systemImage: viewModel.isMonitoring ? "pause.fill" : "play.fill"
                )
            }
            .buttonStyle(GamingButtonStyle(variant: .primary))
        }
    }

    private var cpuCard: some View {
        MetricCardView(
            title: "Procesor (CPU)",
            systemImage: "cpu",
            primaryValue: ByteFormatter.formatPercent(snapshot.cpu.totalUsagePercent),
            subtitle: "\(snapshot.cpu.coreCount) rdzeni",
            loadLevel: snapshot.cpu.loadLevel,
            progress: snapshot.cpu.totalUsagePercent / 100.0,
            sparklineValues: viewModel.cpuHistory,
            sparklineDomain: 0...100,
            details: [
                MetricDetailItem(label: "Użytkownik", value: ByteFormatter.formatPercent(snapshot.cpu.userPercent)),
                MetricDetailItem(label: "System", value: ByteFormatter.formatPercent(snapshot.cpu.systemPercent)),
                MetricDetailItem(label: "Bezczynny", value: ByteFormatter.formatPercent(snapshot.cpu.idlePercent))
            ]
        )
    }

    private var memoryCard: some View {
        MetricCardView(
            title: "Pamięć (RAM)",
            systemImage: "memorychip",
            primaryValue: ByteFormatter.formatBytes(snapshot.memory.usedBytes),
            subtitle: "z \(ByteFormatter.formatBytes(snapshot.memory.totalBytes))",
            loadLevel: snapshot.memory.loadLevel,
            progress: snapshot.memory.usagePercent / 100.0,
            sparklineValues: viewModel.memoryHistory,
            sparklineDomain: 0...100,
            details: [
                MetricDetailItem(label: "Użycie", value: ByteFormatter.formatPercent(snapshot.memory.usagePercent)),
                MetricDetailItem(label: "Skompresowana", value: ByteFormatter.formatBytes(snapshot.memory.compressedBytes)),
                MetricDetailItem(label: "Wolna", value: ByteFormatter.formatBytes(snapshot.memory.freeBytes))
            ]
        )
    }

    private var diskCard: some View {
        let maxDiskMB = max(viewModel.diskThroughputHistoryMB.max() ?? 10, 10)
        return MetricCardView(
            title: "Dysk (SSD)",
            systemImage: "internaldrive",
            primaryValue: ByteFormatter.formatBytes(snapshot.disk.usedBytes),
            subtitle: "wolne \(ByteFormatter.formatBytes(snapshot.disk.freeBytes))",
            loadLevel: snapshot.disk.loadLevel,
            progress: snapshot.disk.usagePercent / 100.0,
            sparklineValues: viewModel.diskThroughputHistoryMB,
            sparklineDomain: 0...(maxDiskMB * 1.15),
            details: [
                MetricDetailItem(label: "Odczyt", value: ByteFormatter.formatRate(snapshot.disk.readBytesPerSecond)),
                MetricDetailItem(label: "Zapis", value: ByteFormatter.formatRate(snapshot.disk.writeBytesPerSecond)),
                MetricDetailItem(label: "Zajętość", value: ByteFormatter.formatPercent(snapshot.disk.usagePercent, decimals: 0))
            ]
        )
    }

    private var networkCard: some View {
        let maxNetMB = max(viewModel.networkThroughputHistoryMB.max() ?? 5, 5)
        return MetricCardView(
            title: "Sieć / Internet",
            systemImage: "network",
            primaryValue: ByteFormatter.formatRate(snapshot.network.downloadBytesPerSecond),
            subtitle: "↑ \(ByteFormatter.formatRate(snapshot.network.uploadBytesPerSecond))",
            loadLevel: nil,
            progress: nil,
            sparklineValues: viewModel.networkThroughputHistoryMB,
            sparklineDomain: 0...(maxNetMB * 1.15),
            details: [
                MetricDetailItem(label: "Pobrano", value: ByteFormatter.formatBytes(snapshot.network.totalReceivedBytes)),
                MetricDetailItem(label: "Wysłano", value: ByteFormatter.formatBytes(snapshot.network.totalSentBytes)),
                MetricDetailItem(label: "Łącznie/s", value: ByteFormatter.formatRate(snapshot.network.totalThroughputBytesPerSecond))
            ]
        )
    }

    private var perCoreCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                Text("OBCIĄŻENIE RDZENI CPU")
                    .font(ThemeTypography.cardHeader)
                    .tracking(0.5)
                    .foregroundStyle(ThemeColors.textSecondary)

                if snapshot.cpu.perCoreUsagePercent.isEmpty {
                    Text("Zbieranie danych o rdzeniach...")
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textTertiary)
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
                                    Text("Rdzeń \(index + 1)")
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
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var memoryBreakdownCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                Text("STRUKTURA PAMIĘCI RAM")
                    .font(ThemeTypography.cardHeader)
                    .tracking(0.5)
                    .foregroundStyle(ThemeColors.textSecondary)

                memoryRow(
                    label: "Aktywna (Active)",
                    bytes: snapshot.memory.activeBytes,
                    total: snapshot.memory.totalBytes
                )
                memoryRow(
                    label: "Zablokowana (Wired)",
                    bytes: snapshot.memory.wiredBytes,
                    total: snapshot.memory.totalBytes
                )
                memoryRow(
                    label: "Skompresowana",
                    bytes: snapshot.memory.compressedBytes,
                    total: snapshot.memory.totalBytes
                )
                memoryRow(
                    label: "Dostępna",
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
        }
    }
}
