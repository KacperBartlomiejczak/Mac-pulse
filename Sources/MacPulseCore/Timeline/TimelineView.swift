import Charts
import SwiftUI

public struct TimelineView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Bindable private var viewModel: TimelineViewModel

    public init(viewModel: TimelineViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: ThemeSpacing.lg) {
                headerSection

                controlsBar

                kpiSummaryRow

                timelineChartCard

                HStack(alignment: .top, spacing: ThemeSpacing.md) {
                    inspectedSampleCard
                        .frame(maxWidth: .infinity)

                    spikesAndCulpritsCard
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(ThemeSpacing.xl)
        }
        .background(ThemeColors.bgCanvas)
        .preferredColorScheme(AppearanceMode.current.preferredColorScheme)
    }

    private var headerSection: some View {
        HStack(alignment: .center, spacing: ThemeSpacing.md) {
            VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                Text(L10n.text("Oś czasu zasobów", en: "Resource Timeline"))
                    .font(ThemeTypography.sectionTitle)
                    .foregroundStyle(ThemeColors.textPrimary)

                Text(L10n.text(
                    "Sprawdź na wykresie, który proces wywołał skok CPU, RAM lub poboru baterii — nawet jeśli już się zamknął",
                    en: "Inspect which process caused a CPU, RAM, or battery drain spike — even after it has already quit"
                ))
                .font(ThemeTypography.caption)
                .foregroundStyle(ThemeColors.textSecondary)
            }

            Spacer()

            HStack(spacing: ThemeSpacing.xs) {
                Button {
                    Task {
                        await viewModel.recordSampleNow()
                    }
                } label: {
                    Label(
                        L10n.text("Zapisz próbkę", en: "Sample Now"),
                        systemImage: "record.circle"
                    )
                }
                .buttonStyle(GamingButtonStyle(variant: .primary))

                Button {
                    viewModel.clearHistory()
                } label: {
                    Label(
                        L10n.text("Wyczyść", en: "Clear"),
                        systemImage: "trash"
                    )
                }
                .buttonStyle(GamingButtonStyle(variant: .secondary))
                .disabled(viewModel.buffer.samples.isEmpty)
            }
        }
    }

    private var controlsBar: some View {
        HStack(spacing: ThemeSpacing.md) {
            // Metric focus pills
            HStack(spacing: ThemeSpacing.xs) {
                ForEach(TimelineMetricFocus.allCases) { metric in
                    let isSelected = viewModel.selectedMetric == metric
                    Button {
                        selectWithMotion {
                            viewModel.selectedMetric = metric
                        }
                    } label: {
                        HStack(spacing: ThemeSpacing.xs) {
                            Image(systemName: metric.systemImage)
                                .font(.system(size: 12, weight: .semibold))
                            Text(metric.title)
                                .font(ThemeTypography.rowPrimary)
                        }
                        .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)
                        .padding(.horizontal, ThemeSpacing.sm)
                        .padding(.vertical, ThemeSpacing.xs)
                    }
                    .buttonStyle(
                        CompactInteractiveButtonStyle(
                            isSelected: isSelected,
                            showsIdleBackground: true,
                            cornerRadius: ThemeSpacing.rowCornerRadius
                        )
                    )
                }
            }

            Spacer()

            // Range pills (1h / 24h)
            HStack(spacing: ThemeSpacing.xxs) {
                ForEach(TimelineTimeRange.allCases) { range in
                    let isSelected = viewModel.selectedRange == range
                    Button {
                        selectWithMotion {
                            viewModel.selectedRange = range
                        }
                    } label: {
                        Text(range.shortTitle)
                            .font(ThemeTypography.rowPrimary)
                            .monospacedDigit()
                            .foregroundStyle(isSelected ? ThemeColors.textPrimary : ThemeColors.textSecondary)
                            .padding(.horizontal, ThemeSpacing.sm)
                            .padding(.vertical, ThemeSpacing.xs)
                    }
                    .buttonStyle(
                        CompactInteractiveButtonStyle(
                            isSelected: isSelected,
                            cornerRadius: ThemeSpacing.rowCornerRadius
                        )
                    )
                }
            }
            .padding(ThemeSpacing.xxs)
            .background(
                RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                    .fill(ThemeColors.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: ThemeSpacing.controlCornerRadius, style: .continuous)
                            .strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                    )
            )
        }
    }

    private var kpiSummaryRow: some View {
        let peakSample = viewModel.peakSample
        let peakValueText = peakSample.map { viewModel.formatMetricValue(viewModel.chartValue(for: $0)) } ?? "—"
        let peakTimeText = peakSample.map { Self.timeFormatter.string(from: $0.timestamp) } ?? L10n.text("Brak danych", en: "No data")

        let avgText = viewModel.displayedSamples.isEmpty
            ? "—"
            : viewModel.formatMetricValue(viewModel.averageMetricValue)

        let topCulprit = viewModel.topCulprits.first
        let culpritTitle = topCulprit?.name ?? "—"
        let culpritSubtitle: String = {
            guard let topCulprit else {
                return L10n.text("Zbieranie historii…", en: "Collecting history…")
            }
            switch viewModel.selectedMetric {
            case .cpu, .battery:
                return L10n.text(
                    "Szczyt \(ByteFormatter.formatPercent(topCulprit.peakCPUPercent, decimals: 0)) · \(topCulprit.occurrences) próbek",
                    en: "Peak \(ByteFormatter.formatPercent(topCulprit.peakCPUPercent, decimals: 0)) · \(topCulprit.occurrences) samples"
                )
            case .memory:
                return L10n.text(
                    "Szczyt \(ByteFormatter.formatBytes(topCulprit.peakMemoryBytes)) · \(topCulprit.occurrences) próbek",
                    en: "Peak \(ByteFormatter.formatBytes(topCulprit.peakMemoryBytes)) · \(topCulprit.occurrences) samples"
                )
            }
        }()

        return HStack(spacing: ThemeSpacing.md) {
            summaryKPICard(
                header: L10n.text("SZCZYT (\(viewModel.selectedRange.shortTitle))", en: "PEAK (\(viewModel.selectedRange.shortTitle))"),
                value: peakValueText,
                subtitle: peakTimeText,
                systemImage: "arrow.up.right.circle.fill",
                accentColor: ThemeColors.statusCritical
            )

            summaryKPICard(
                header: L10n.text("ŚREDNIA", en: "AVERAGE"),
                value: avgText,
                subtitle: L10n.text(
                    "\(viewModel.displayedSamples.count) próbek w oknie",
                    en: "\(viewModel.displayedSamples.count) samples in window"
                ),
                systemImage: "waveform.path.ecg",
                accentColor: ThemeColors.accentCyan
            )

            summaryKPICard(
                header: L10n.text("GŁÓWNY WINOWAJCA", en: "TOP CULPRIT"),
                value: culpritTitle,
                subtitle: culpritSubtitle,
                systemImage: "flame.fill",
                accentColor: ThemeColors.accentPurple
            )
        }
    }

    private func summaryKPICard(
        header: String,
        value: String,
        subtitle: String,
        systemImage: String,
        accentColor: Color
    ) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: systemImage)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(accentColor)
                    Text(header)
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textSecondary)
                    Spacer(minLength: 0)
                }

                Text(value)
                    .font(ThemeTypography.kpiValue)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .truncationMode(.tail)

                Text(subtitle)
                    .font(ThemeTypography.caption)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var timelineChartCard: some View {
        let samples = viewModel.displayedSamples
        let yMax: Double = {
            switch viewModel.selectedMetric {
            case .cpu, .memory:
                return 100
            case .battery:
                if viewModel.hasBatteryDischargeData {
                    let peak = samples.compactMap(\.batteryDischargeWatts).max() ?? 30
                    return max(ceil(peak / 10.0) * 10.0, 30)
                }
                return 100
            }
        }()

        return GlassCard(isHighlighted: viewModel.selectedSample != nil) {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                HStack(alignment: .center, spacing: ThemeSpacing.sm) {
                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                        Text(L10n.text(
                            "HISTORIA OBCIĄŻENIA — \(viewModel.selectedMetric.title.uppercased())",
                            en: "LOAD HISTORY — \(viewModel.selectedMetric.title.uppercased())"
                        ))
                        .font(ThemeTypography.cardHeader)
                        .tracking(0.5)
                        .foregroundStyle(ThemeColors.textSecondary)

                        Text(L10n.text(
                            "Kliknij lub przeciągnij po wykresie, aby podejrzeć aktywne procesy z danego momentu",
                            en: "Click or scrub along the chart to inspect processes active at any moment"
                        ))
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                    }

                    Spacer()

                    if viewModel.selectedSample != nil {
                        Button {
                            selectWithMotion {
                                viewModel.clearSelection()
                            }
                        } label: {
                            Text(L10n.text("Wróć do najnowszej", en: "Latest Sample"))
                        }
                        .buttonStyle(GamingButtonStyle(variant: .secondary))
                    }
                }

                if samples.count < 2 {
                    VStack(spacing: ThemeSpacing.sm) {
                        Image(systemName: "clock.arrow.trianglehead.counterclockwise.rotate.90")
                            .font(.system(size: 28, weight: .medium))
                            .foregroundStyle(ThemeColors.brandGradient)

                        Text(L10n.text(
                            "Zbieranie próbek osi czasu…",
                            en: "Collecting timeline samples…"
                        ))
                        .font(ThemeTypography.rowPrimary)
                        .foregroundStyle(ThemeColors.textPrimary)

                        Text(L10n.text(
                            "MacPulse automatycznie zapisuje stan zasobów co 15 sekund w lekkim buforze kołowym (do 24h).",
                            en: "MacPulse automatically records resource snapshots every 15 seconds in a lightweight 24h ring buffer."
                        ))
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                        .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 220)
                } else {
                    Chart {
                        ForEach(samples) { sample in
                            let yVal = viewModel.chartValue(for: sample)

                            AreaMark(
                                x: .value("Time", sample.timestamp),
                                y: .value("Value", yVal)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(ThemeColors.chartAreaGradient)

                            LineMark(
                                x: .value("Time", sample.timestamp),
                                y: .value("Value", yVal)
                            )
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                            .foregroundStyle(ThemeColors.brandHorizontalGradient)
                        }

                        if let inspected = viewModel.inspectedSample {
                            let yVal = viewModel.chartValue(for: inspected)
                            RuleMark(x: .value("Selected", inspected.timestamp))
                                .foregroundStyle(ThemeColors.accentPurple.opacity(0.65))
                                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))

                            PointMark(
                                x: .value("Selected", inspected.timestamp),
                                y: .value("Value", yVal)
                            )
                            .symbolSize(64)
                            .foregroundStyle(ThemeColors.accentCyan)
                        }
                    }
                    .chartYScale(domain: 0...yMax)
                    .chartYAxis {
                        AxisMarks(position: .leading) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                .foregroundStyle(ThemeColors.borderSubtle)
                            AxisValueLabel {
                                if let doubleVal = value.as(Double.self) {
                                    Text(viewModel.formatMetricValue(doubleVal))
                                        .font(ThemeTypography.micro)
                                        .monospacedDigit()
                                        .foregroundStyle(ThemeColors.textSecondary)
                                }
                            }
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: 6)) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                .foregroundStyle(ThemeColors.borderSubtle)
                            AxisValueLabel {
                                if let dateVal = value.as(Date.self) {
                                    Text(Self.timeFormatter.string(from: dateVal))
                                        .font(ThemeTypography.micro)
                                        .monospacedDigit()
                                        .foregroundStyle(ThemeColors.textSecondary)
                                }
                            }
                        }
                    }
                    .chartOverlay { proxy in
                        GeometryReader { geometry in
                            Rectangle()
                                .fill(Color.clear)
                                .contentShape(Rectangle())
                                .gesture(
                                    DragGesture(minimumDistance: 0)
                                        .onChanged { value in
                                            guard let plotFrame = proxy.plotFrame else { return }
                                            let origin = geometry[plotFrame].origin
                                            let locationX = value.location.x - origin.x
                                            if let date: Date = proxy.value(atX: locationX) {
                                                viewModel.selectSample(near: date)
                                            }
                                        }
                                )
                        }
                    }
                    .frame(height: 220)
                }
            }
        }
    }

    private var inspectedSampleCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                HStack {
                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                        Text(L10n.text("MOMENT NA OSI CZASU", en: "INSPECTED MOMENT"))
                            .font(ThemeTypography.cardHeader)
                            .tracking(0.5)
                            .foregroundStyle(ThemeColors.textSecondary)

                        if let sample = viewModel.inspectedSample {
                            Text(Self.fullTimeFormatter.string(from: sample.timestamp))
                                .font(ThemeTypography.caption)
                                .monospacedDigit()
                                .foregroundStyle(ThemeColors.textPrimary)
                        } else {
                            Text(L10n.text("Brak próbki", en: "No sample"))
                                .font(ThemeTypography.caption)
                                .foregroundStyle(ThemeColors.textSecondary)
                        }
                    }

                    Spacer()

                    if let sample = viewModel.inspectedSample {
                        Text(viewModel.formatMetricValue(viewModel.chartValue(for: sample)))
                            .font(.system(size: 16, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(ThemeColors.textPrimary)
                            .padding(.horizontal, ThemeSpacing.sm)
                            .padding(.vertical, ThemeSpacing.xxs)
                            .background(ThemeColors.bgSurfaceHover, in: Capsule())
                    }
                }

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                if let sample = viewModel.inspectedSample {
                    let processes = sample.topProcesses(for: viewModel.selectedMetric)
                    if processes.isEmpty {
                        Text(L10n.text(
                            "Brak zarejestrowanych ciężkich procesów w tym momencie.",
                            en: "No heavy processes recorded at this moment."
                        ))
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                    } else {
                        VStack(spacing: ThemeSpacing.xs) {
                            ForEach(processes) { proc in
                                HStack(spacing: ThemeSpacing.sm) {
                                    Image(systemName: proc.isApplication ? "app.fill" : "gearshape.2.fill")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(ThemeColors.brandGradient)
                                        .frame(width: 20)

                                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                                        Text(proc.name)
                                            .font(ThemeTypography.rowPrimary)
                                            .foregroundStyle(ThemeColors.textPrimary)
                                            .lineLimit(1)

                                        Text("PID \(proc.pid)")
                                            .font(ThemeTypography.micro)
                                            .monospacedDigit()
                                            .foregroundStyle(ThemeColors.textSecondary)
                                    }

                                    Spacer()

                                    VStack(alignment: .trailing, spacing: ThemeSpacing.xxs) {
                                        Text(ByteFormatter.formatPercent(proc.cpuPercent, decimals: 1))
                                            .font(ThemeTypography.rowPrimary)
                                            .monospacedDigit()
                                            .foregroundStyle(ThemeColors.textPrimary)

                                        Text(ByteFormatter.formatBytes(proc.memoryBytes))
                                            .font(ThemeTypography.micro)
                                            .monospacedDigit()
                                            .foregroundStyle(ThemeColors.textSecondary)
                                    }
                                }
                                .padding(.horizontal, ThemeSpacing.sm)
                                .padding(.vertical, ThemeSpacing.xs)
                                .background(
                                    RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                                        .fill(ThemeColors.bgCanvas.opacity(0.4))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                                        .strokeBorder(ThemeColors.borderSubtle, lineWidth: 1)
                                )
                            }
                        }
                    }
                } else {
                    Text(L10n.text(
                        "Po zebraniu pierwszych próbek zobaczysz tutaj listę procesów z wybranego punktu wykresu.",
                        en: "Once samples are recorded, you will see the active processes at any chosen chart point."
                    ))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                }
            }
        }
    }

    private var spikesAndCulpritsCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                Text(L10n.text("WYKRYTE SKOKI I WINOWAJCY", en: "DETECTED SPIKES & CULPRITS"))
                    .font(ThemeTypography.cardHeader)
                    .tracking(0.5)
                    .foregroundStyle(ThemeColors.textSecondary)

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                if !viewModel.spikeEvents.isEmpty {
                    VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                        Text(L10n.text("Skoki obciążenia (kliknij, aby przejść)", en: "Load Spikes (click to jump)"))
                            .font(ThemeTypography.caption)
                            .foregroundStyle(ThemeColors.textSecondary)

                        ForEach(viewModel.spikeEvents.prefix(5)) { event in
                            let isSelected = viewModel.selectedSample?.id == event.sampleID

                            Button {
                                selectWithMotion {
                                    viewModel.selectSpike(event)
                                }
                            } label: {
                                HStack(spacing: ThemeSpacing.sm) {
                                    Circle()
                                        .fill(ThemeColors.statusCritical)
                                        .frame(width: 8, height: 8)
                                        .accessibilityHidden(true)

                                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                                        Text(event.culpritName ?? L10n.text("Skok systemowy", en: "System Spike"))
                                            .font(ThemeTypography.rowPrimary)
                                            .foregroundStyle(ThemeColors.textPrimary)
                                            .lineLimit(1)

                                        Text(Self.fullTimeFormatter.string(from: event.timestamp))
                                            .font(ThemeTypography.micro)
                                            .monospacedDigit()
                                            .foregroundStyle(ThemeColors.textSecondary)
                                    }

                                    Spacer()

                                    Text(viewModel.formatMetricValue(event.peakValue))
                                        .font(ThemeTypography.rowPrimary)
                                        .monospacedDigit()
                                        .foregroundStyle(ThemeColors.statusCritical)
                                }
                                .padding(.horizontal, ThemeSpacing.sm)
                                .padding(.vertical, ThemeSpacing.xs)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(
                                CompactInteractiveButtonStyle(
                                    isSelected: isSelected,
                                    showsIdleBackground: true,
                                    cornerRadius: ThemeSpacing.rowCornerRadius
                                )
                            )
                        }
                    }
                } else {
                    HStack(spacing: ThemeSpacing.xs) {
                        Image(systemName: "checkmark.shield.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(ThemeColors.statusOptimal)
                        Text(L10n.text(
                            "Brak krytycznych skoków obciążenia w wybranym oknie czasu.",
                            en: "No critical load spikes detected in the selected time range."
                        ))
                        .font(ThemeTypography.caption)
                        .foregroundStyle(ThemeColors.textSecondary)
                    }
                }

                if !viewModel.topCulprits.isEmpty {
                    Divider()
                        .overlay(ThemeColors.borderSubtle)

                    VStack(alignment: .leading, spacing: ThemeSpacing.xs) {
                        Text(L10n.text("Najczęstsze procesy w oknie", en: "Top Consumers in Window"))
                            .font(ThemeTypography.caption)
                            .foregroundStyle(ThemeColors.textSecondary)

                        ForEach(viewModel.topCulprits.prefix(5)) { culprit in
                            HStack(spacing: ThemeSpacing.sm) {
                                Text(culprit.name)
                                    .font(ThemeTypography.rowPrimary)
                                    .foregroundStyle(ThemeColors.textPrimary)
                                    .lineLimit(1)

                                Spacer()

                                Text(
                                    viewModel.selectedMetric == .memory
                                        ? ByteFormatter.formatBytes(culprit.peakMemoryBytes)
                                        : ByteFormatter.formatPercent(culprit.peakCPUPercent, decimals: 0)
                                )
                                .font(ThemeTypography.rowPrimary)
                                .monospacedDigit()
                                .foregroundStyle(ThemeColors.textPrimary)

                                Text("×\(culprit.occurrences)")
                                    .font(ThemeTypography.micro)
                                    .monospacedDigit()
                                    .foregroundStyle(ThemeColors.textSecondary)
                                    .padding(.horizontal, ThemeSpacing.xs)
                                    .padding(.vertical, ThemeSpacing.xxs)
                                    .background(ThemeColors.bgSurfaceHover, in: Capsule())
                            }
                            .padding(.horizontal, ThemeSpacing.sm)
                            .padding(.vertical, ThemeSpacing.xs)
                            .background(
                                RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                                    .fill(ThemeColors.bgCanvas.opacity(0.35))
                            )
                        }
                    }
                }
            }
        }
    }

    private func selectWithMotion(_ update: () -> Void) {
        if reduceMotion {
            update()
        } else {
            withAnimation(.easeOut(duration: 0.15)) {
                update()
            }
        }
    }

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let fullTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()
}
