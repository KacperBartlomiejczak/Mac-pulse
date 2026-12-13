import Foundation

public enum BatteryMetricsParser {
    public static func parse(properties: [String: Any]) -> BatteryMetrics {
        guard !properties.isEmpty else {
            return .unavailable
        }

        let currentCapacity = doubleValue(properties["CurrentCapacity"])
        let maxCapacity = doubleValue(properties["MaxCapacity"])
        let rawCurrent = doubleValue(properties["AppleRawCurrentCapacity"])
        let rawMax = doubleValue(properties["AppleRawMaxCapacity"]) ?? doubleValue(properties["NominalChargeCapacity"])
        let designCapacity = doubleValue(properties["DesignCapacity"])

        let chargePercent: Double
        if let current = currentCapacity, let maxCap = maxCapacity, maxCap > 0 {
            chargePercent = (current / maxCap) * 100.0
        } else if let current = rawCurrent, let maxCap = rawMax, maxCap > 0 {
            chargePercent = (current / maxCap) * 100.0
        } else {
            return .unavailable
        }

        let healthPercent: Double
        if let rawMax, let designCapacity, designCapacity > 0 {
            healthPercent = (rawMax / designCapacity) * 100.0
        } else {
            healthPercent = 100.0
        }

        let isCharging = boolValue(properties["IsCharging"]) ?? false
        let isPluggedIn = boolValue(properties["ExternalConnected"]) ?? isCharging
        let cycleCount = intValue(properties["CycleCount"]) ?? 0

        let powerWatts: Double?
        if let voltageMV = int64Value(properties["Voltage"]),
           let amperageMA = int64Value(properties["InstantAmperage"]) ?? int64Value(properties["Amperage"]),
           voltageMV > 0 {
            powerWatts = (Double(voltageMV) * Double(amperageMA)) / 1_000_000.0
        } else {
            powerWatts = nil
        }

        let rawMinutes = intValue(properties["TimeRemaining"])
            ?? (isCharging ? intValue(properties["AvgTimeToFull"]) : intValue(properties["AvgTimeToEmpty"]))
        let timeRemainingMinutes: Int? = rawMinutes.flatMap { ($0 > 0 && $0 < 6000) ? $0 : nil }

        let temperatureCelsius: Double?
        if let rawTemp = doubleValue(properties["Temperature"]) {
            let celsius = rawTemp / 100.0
            temperatureCelsius = (5.0...95.0).contains(celsius) ? celsius : nil
        } else {
            temperatureCelsius = nil
        }

        return BatteryMetrics(
            isPresent: true,
            chargePercent: chargePercent,
            isCharging: isCharging,
            isPluggedIn: isPluggedIn,
            cycleCount: cycleCount,
            healthPercent: healthPercent,
            powerWatts: powerWatts,
            timeRemainingMinutes: timeRemainingMinutes,
            temperatureCelsius: temperatureCelsius
        )
    }

    private static func doubleValue(_ value: Any?) -> Double? {
        (value as? NSNumber)?.doubleValue
    }

    private static func intValue(_ value: Any?) -> Int? {
        (value as? NSNumber)?.intValue
    }

    private static func int64Value(_ value: Any?) -> Int64? {
        (value as? NSNumber)?.int64Value
    }

    private static func boolValue(_ value: Any?) -> Bool? {
        if let boolVal = value as? Bool {
            return boolVal
        }
        if let num = value as? NSNumber {
            return num.boolValue
        }
        return nil
    }
}
