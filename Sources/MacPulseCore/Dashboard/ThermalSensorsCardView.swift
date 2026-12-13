import SwiftUI

struct ThermalSensorsCardView: View {
    let thermal: ThermalMetrics

    private let sensorColumns = [
        GridItem(.flexible(), spacing: ThemeSpacing.md),
        GridItem(.flexible(), spacing: ThemeSpacing.md)
    ]

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: ThemeSpacing.md) {
                headerRow

                HStack(alignment: .top, spacing: ThemeSpacing.lg) {
                    sensorsColumn
                        .frame(maxWidth: .infinity, alignment: .topLeading)

                    Divider()
                        .overlay(ThemeColors.borderSubtle)

                    fansColumn
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                }
            }
        }
    }

    private var headerRow: some View {
        HStack(spacing: ThemeSpacing.xs) {
            ZStack {
                RoundedRectangle(cornerRadius: ThemeSpacing.rowCornerRadius, style: .continuous)
                    .fill(ThemeColors.accentPurple.opacity(0.14))
                    .frame(width: 28, height: 28)

                Image(systemName: "thermometer.high")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(ThemeColors.brandGradient)
                    .accessibilityHidden(true)
            }

            Text(L10n.text("CZUJNIKI TEMPERATUR I WENTYLATORY", en: "THERMAL SENSORS & FANS"))
                .font(ThemeTypography.cardHeader)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)

            Spacer()

            if let peak = thermal.peakTemperatureCelsius {
                HStack(spacing: ThemeSpacing.xxs) {
                    Text(L10n.text("Szczyt", en: "Peak"))
                        .font(ThemeTypography.micro)
                        .foregroundStyle(ThemeColors.textSecondary)
                    Text(String(format: "%.1f °C", peak))
                        .font(ThemeTypography.micro)
                        .fontWeight(.semibold)
                        .monospacedDigit()
                        .foregroundStyle(color(for: peak >= 85 ? .critical : (peak >= 65 ? .elevated : .optimal)))
                }
                .padding(.horizontal, ThemeSpacing.xs)
                .padding(.vertical, ThemeSpacing.xxs)
                .background(
                    Capsule()
                        .fill(ThemeColors.bgElevated)
                        .overlay(Capsule().strokeBorder(ThemeColors.borderSubtle, lineWidth: 1))
                )
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var sensorsColumn: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
            Text(L10n.text("TEMPERATURY", en: "TEMPERATURES"))
                .font(ThemeTypography.micro)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)

            if thermal.sensors.isEmpty {
                Text(L10n.text(
                    "Brak dostępnych czujników SMC na tym urządzeniu",
                    en: "No SMC temperature sensors available on this Mac"
                ))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .padding(.vertical, ThemeSpacing.xs)
            } else {
                LazyVGrid(columns: sensorColumns, spacing: ThemeSpacing.sm) {
                    ForEach(thermal.sensors) { sensor in
                        sensorItem(sensor)
                    }
                }
            }
        }
    }

    private func sensorItem(_ sensor: ThermalSensorReading) -> some View {
        let levelColor = color(for: sensor.loadLevel)
        let normalizedProgress = min(max((sensor.temperatureCelsius - 20.0) / 80.0, 0), 1)

        return VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
            HStack(spacing: ThemeSpacing.xs) {
                Image(systemName: sensor.category.systemImage)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(ThemeColors.textSecondary)
                    .accessibilityHidden(true)

                Text(sensor.name)
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)

                Spacer(minLength: ThemeSpacing.xs)

                Text(String(format: "%.1f °C", sensor.temperatureCelsius))
                    .font(ThemeTypography.rowPrimary)
                    .monospacedDigit()
                    .foregroundStyle(levelColor)
            }

            GradientProgressBar(progress: normalizedProgress, height: 4)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(sensor.name): \(String(format: "%.1f", sensor.temperatureCelsius)) °C")
    }

    private var fansColumn: some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
            Text(L10n.text("CHŁODZENIE (RPM)", en: "COOLING (RPM)"))
                .font(ThemeTypography.micro)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)

            if thermal.fans.isEmpty {
                HStack(spacing: ThemeSpacing.xs) {
                    Image(systemName: "wind")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(ThemeColors.statusOptimal)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
                        Text(L10n.text("Chłodzenie pasywne", en: "Passive cooling"))
                            .font(ThemeTypography.rowPrimary)
                            .foregroundStyle(ThemeColors.textPrimary)
                        Text(L10n.text(
                            "Brak aktywnych wentylatorów lub odczyt SMC niedostępny",
                            en: "Fanless Mac or SMC fan telemetry unavailable"
                        ))
                            .font(ThemeTypography.micro)
                            .foregroundStyle(ThemeColors.textSecondary)
                    }
                }
                .padding(.vertical, ThemeSpacing.xs)
                .accessibilityElement(children: .combine)
            } else {
                VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                    ForEach(thermal.fans) { fan in
                        fanItem(fan)
                    }
                }
            }
        }
    }

    private func fanItem(_ fan: FanReading) -> some View {
        let levelColor = color(for: fan.loadLevel)
        let progress = (fan.speedPercent ?? min(Double(fan.currentRPM) / 6000.0 * 100.0, 100.0)) / 100.0

        return VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
            HStack(spacing: ThemeSpacing.xs) {
                Image(systemName: "fan.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(fan.currentRPM > 0 ? ThemeColors.accentCyan : ThemeColors.textTertiary)
                    .accessibilityHidden(true)

                Text(fan.name)
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)

                Spacer(minLength: ThemeSpacing.xs)

                Text("\(fan.currentRPM) RPM")
                    .font(ThemeTypography.rowPrimary)
                    .monospacedDigit()
                    .foregroundStyle(levelColor)
            }

            GradientProgressBar(progress: progress, height: 4)
                .accessibilityHidden(true)

            if let minRPM = fan.minRPM, let maxRPM = fan.maxRPM, maxRPM > 0 {
                HStack {
                    Text(L10n.text("Zakres: \(minRPM)–\(maxRPM) RPM", en: "Range: \(minRPM)–\(maxRPM) RPM"))
                        .font(ThemeTypography.micro)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textTertiary)
                    Spacer()
                    if let percent = fan.speedPercent {
                        Text(ByteFormatter.formatPercent(percent, decimals: 0))
                            .font(ThemeTypography.micro)
                            .monospacedDigit()
                            .foregroundStyle(ThemeColors.textSecondary)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(fan.name): \(fan.currentRPM) RPM")
    }

    private func color(for level: ResourceLoadLevel) -> Color {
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
