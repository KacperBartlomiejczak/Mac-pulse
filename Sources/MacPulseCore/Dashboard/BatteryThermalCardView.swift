import SwiftUI

struct BatteryThermalCardView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    let battery: BatteryMetrics
    let thermal: ThermalMetrics

    private var isCritical: Bool {
        thermal.state == .critical || (battery.isPresent && battery.loadLevel == .critical)
    }

    private var statusColor: Color {
        switch maxLoadLevel {
        case .optimal:
            return ThemeColors.statusOptimal
        case .elevated:
            return ThemeColors.statusElevated
        case .critical:
            return ThemeColors.statusCritical
        }
    }

    private var maxLoadLevel: ResourceLoadLevel {
        if thermal.state == .critical || battery.loadLevel == .critical {
            return .critical
        }
        if thermal.state == .serious || battery.loadLevel == .elevated {
            return .elevated
        }
        return .optimal
    }

    private var batteryIconName: String {
        guard battery.isPresent else { return "bolt.fill" }
        if battery.isCharging {
            return "battery.100percent.bolt"
        }
        switch battery.chargePercent {
        case 85...:
            return "battery.100percent"
        case 60..<85:
            return "battery.75percent"
        case 35..<60:
            return "battery.50percent"
        case 15..<35:
            return "battery.25percent"
        default:
            return "battery.0percent"
        }
    }

    var body: some View {
        GlassCard(isHighlighted: isHovered || isCritical) {
            VStack(alignment: .leading, spacing: ThemeSpacing.sm) {
                headerRow
                primaryValueRow

                if battery.isPresent {
                    GradientProgressBar(progress: battery.chargePercent / 100.0, height: 8)
                        .accessibilityLabel(L10n.text("Poziom naładowania baterii", en: "Battery charge level"))
                }

                thermalStatusRow

                Spacer(minLength: 0)

                Divider()
                    .overlay(ThemeColors.borderSubtle)

                detailsRow
            }
            .frame(maxHeight: .infinity, alignment: .topLeading)
        }
        .onHover { hovering in
            if reduceMotion {
                isHovered = hovering
            } else {
                withAnimation(.easeOut(duration: 0.16)) {
                    isHovered = hovering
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

                Image(systemName: batteryIconName)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(ThemeColors.brandGradient)
                    .accessibilityHidden(true)
            }

            Text(
                battery.isPresent
                    ? L10n.text("BATERIA I TERMIKA", en: "BATTERY & THERMAL")
                    : L10n.text("TERMIKA I ZASILANIE", en: "THERMAL & POWER")
            )
                .font(ThemeTypography.cardHeader)
                .tracking(0.5)
                .foregroundStyle(ThemeColors.textSecondary)

            Spacer()

            if thermal.isLowPowerModeEnabled {
                Text(L10n.text("Tryb oszczędny", en: "Low Power"))
                    .font(ThemeTypography.micro)
                    .foregroundStyle(ThemeColors.textPrimary)
                    .padding(.horizontal, ThemeSpacing.xs)
                    .padding(.vertical, ThemeSpacing.xxs)
                    .background(
                        Capsule()
                            .fill(ThemeColors.statusElevated.opacity(0.24))
                    )
            }

            HStack(spacing: ThemeSpacing.xxs) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                    .accessibilityHidden(true)
                Text(thermal.state.title)
                    .font(ThemeTypography.micro)
                    .foregroundStyle(statusColor)
            }
            .padding(.horizontal, ThemeSpacing.xs)
            .padding(.vertical, ThemeSpacing.xxs)
            .background(
                Capsule()
                    .fill(statusColor.opacity(0.14))
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(L10n.text("Stan termiczny: \(thermal.state.title)", en: "Thermal state: \(thermal.state.title)"))
        }
    }

    private var primaryValueRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: ThemeSpacing.xs) {
            if battery.isPresent {
                Text(ByteFormatter.formatPercent(battery.chargePercent, decimals: 0))
                    .font(ThemeTypography.kpiValue)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textPrimary)

                Spacer(minLength: ThemeSpacing.xs)

                Text(primarySubtitle)
                    .font(ThemeTypography.caption)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
                    .lineLimit(1)
            } else {
                Text(thermal.state.title)
                    .font(ThemeTypography.kpiValue)
                    .foregroundStyle(ThemeColors.textPrimary)

                Spacer(minLength: ThemeSpacing.xs)

                Text(L10n.text("Zasilanie sieciowe", en: "AC Power"))
                    .font(ThemeTypography.caption)
                    .foregroundStyle(ThemeColors.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var primarySubtitle: String {
        if let minutes = battery.timeRemainingMinutes {
            let formatted = formatMinutes(minutes)
            return battery.isCharging
                ? L10n.text("Ładowanie • \(formatted) do pełna", en: "Charging • \(formatted) to full")
                : L10n.text("Bateria • ~\(formatted)", en: "Battery • ~\(formatted)")
        }
        return battery.statusDescription
    }

    private var thermalStatusRow: some View {
        HStack(spacing: ThemeSpacing.md) {
            if let watts = battery.powerWatts {
                HStack(spacing: ThemeSpacing.xxs) {
                    Image(systemName: watts >= 0 ? "bolt.fill" : "arrow.down.circle.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(watts >= 0 ? ThemeColors.statusOptimal : ThemeColors.accentCyan)
                        .accessibilityHidden(true)
                    Text(formatWatts(watts))
                        .font(ThemeTypography.caption)
                        .fontWeight(.medium)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(L10n.text("Moc: \(formatWatts(watts))", en: "Power: \(formatWatts(watts))"))
            }

            if let temp = thermal.cpuTemperatureCelsius ?? thermal.peakTemperatureCelsius {
                let isCPU = thermal.cpuTemperatureCelsius != nil
                let tempColor: Color = if temp >= (isCPU ? 85 : 45) {
                    ThemeColors.statusCritical
                } else if temp >= (isCPU ? 65 : 38) {
                    ThemeColors.statusElevated
                } else {
                    ThemeColors.textSecondary
                }
                HStack(spacing: ThemeSpacing.xxs) {
                    Image(systemName: "thermometer.medium")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(tempColor)
                        .accessibilityHidden(true)
                    Text(isCPU ? String(format: "CPU %.0f °C", temp) : String(format: "%.1f °C", temp))
                        .font(ThemeTypography.caption)
                        .fontWeight(.medium)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(
                    isCPU
                        ? L10n.text("Temperatura CPU: \(String(format: "%.1f", temp)) stopni Celsjusza", en: "CPU temperature: \(String(format: "%.1f", temp)) degrees Celsius")
                        : L10n.text("Temperatura: \(String(format: "%.1f", temp)) stopni Celsjusza", en: "Temperature: \(String(format: "%.1f", temp)) degrees Celsius")
                )
            }

            if let fanRPM = thermal.maxFanRPM {
                HStack(spacing: ThemeSpacing.xxs) {
                    Image(systemName: "fan.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(fanRPM > 0 ? ThemeColors.accentCyan : ThemeColors.textTertiary)
                        .accessibilityHidden(true)
                    Text("\(fanRPM) RPM")
                        .font(ThemeTypography.caption)
                        .fontWeight(.medium)
                        .monospacedDigit()
                        .foregroundStyle(ThemeColors.textPrimary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(L10n.text("Wentylator: \(fanRPM) obrotów na minutę", en: "Fan speed: \(fanRPM) RPM"))
            }

            Spacer()

            HStack(spacing: ThemeSpacing.xxs) {
                Image(systemName: "clock")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(ThemeColors.textSecondary)
                    .accessibilityHidden(true)
                Text(L10n.text("Czas pracy \(formatUptime(thermal.uptimeSeconds))", en: "Uptime \(formatUptime(thermal.uptimeSeconds))"))
                    .font(ThemeTypography.micro)
                    .monospacedDigit()
                    .foregroundStyle(ThemeColors.textSecondary)
            }
            .accessibilityElement(children: .combine)
        }
        .frame(minHeight: 24)
    }

    private var detailsRow: some View {
        HStack(spacing: ThemeSpacing.md) {
            if battery.isPresent {
                detailItem(
                    label: L10n.text("Zdrowie", en: "Health"),
                    value: ByteFormatter.formatPercent(battery.healthPercent, decimals: 0)
                )
                detailItem(
                    label: L10n.text("Cykle", en: "Cycles"),
                    value: "\(battery.cycleCount)"
                )
                detailItem(
                    label: L10n.text("Stan", en: "Source"),
                    value: battery.isPluggedIn
                        ? L10n.text("Zasilacz", en: "AC Adapter")
                        : L10n.text("Bateria", en: "Battery")
                )
            } else {
                detailItem(
                    label: L10n.text("Termika", en: "Thermal"),
                    value: thermal.state.title
                )
                detailItem(
                    label: L10n.text("Tryb mocy", en: "Power Mode"),
                    value: thermal.isLowPowerModeEnabled
                        ? L10n.text("Oszczędny", en: "Low Power")
                        : L10n.text("Normalny", en: "Normal")
                )
                detailItem(
                    label: L10n.text("Czas pracy", en: "Uptime"),
                    value: formatUptime(thermal.uptimeSeconds)
                )
            }
        }
    }

    private func detailItem(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: ThemeSpacing.xxs) {
            Text(label)
                .font(ThemeTypography.micro)
                .foregroundStyle(ThemeColors.textSecondary)
            Text(value)
                .font(ThemeTypography.rowPrimary)
                .monospacedDigit()
                .foregroundStyle(ThemeColors.textPrimary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func formatWatts(_ watts: Double) -> String {
        let magnitude = abs(watts)
        if watts > 0.05 {
            return String(format: "+%.1f W", magnitude)
        } else if watts < -0.05 {
            return String(format: "-%.1f W", magnitude)
        }
        return "0.0 W"
    }

    private func formatMinutes(_ minutes: Int) -> String {
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 {
            return "\(hours)h \(mins)m"
        }
        return "\(mins)m"
    }

    private func formatUptime(_ seconds: TimeInterval) -> String {
        let totalMinutes = Int(seconds) / 60
        let days = totalMinutes / (60 * 24)
        let hours = (totalMinutes % (60 * 24)) / 60
        let mins = totalMinutes % 60
        if days > 0 {
            return "\(days)d \(hours)h"
        }
        if hours > 0 {
            return "\(hours)h \(mins)m"
        }
        return "\(mins)m"
    }
}
