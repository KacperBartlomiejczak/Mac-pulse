import Foundation

public struct BatteryMetrics: Sendable, Equatable {
    public let isPresent: Bool
    public let chargePercent: Double
    public let isCharging: Bool
    public let isPluggedIn: Bool
    public let cycleCount: Int
    public let healthPercent: Double
    /// Positive when charging, negative when discharging (in Watts).
    public let powerWatts: Double?
    public let timeRemainingMinutes: Int?
    public let temperatureCelsius: Double?

    public init(
        isPresent: Bool,
        chargePercent: Double = 0,
        isCharging: Bool = false,
        isPluggedIn: Bool = false,
        cycleCount: Int = 0,
        healthPercent: Double = 100,
        powerWatts: Double? = nil,
        timeRemainingMinutes: Int? = nil,
        temperatureCelsius: Double? = nil
    ) {
        self.isPresent = isPresent
        self.chargePercent = min(max(chargePercent, 0), 100)
        self.isCharging = isCharging
        self.isPluggedIn = isPluggedIn
        self.cycleCount = max(cycleCount, 0)
        self.healthPercent = min(max(healthPercent, 0), 100)
        self.powerWatts = powerWatts
        self.timeRemainingMinutes = timeRemainingMinutes.flatMap { $0 > 0 && $0 < 6000 ? $0 : nil }
        self.temperatureCelsius = temperatureCelsius
    }

    public var loadLevel: ResourceLoadLevel {
        guard isPresent else { return .optimal }
        if isCharging || isPluggedIn {
            return .optimal
        }
        if chargePercent <= 15 {
            return .critical
        } else if chargePercent <= 30 {
            return .elevated
        }
        return .optimal
    }

    public var statusDescription: String {
        guard isPresent else { return L10n.text("Zasilanie sieciowe", en: "AC Power") }
        if isCharging {
            return L10n.text("Ładowanie", en: "Charging")
        }
        if isPluggedIn {
            return L10n.text("Naładowana (zasilacz)", en: "Charged (AC)")
        }
        return L10n.text("Praca na baterii", en: "On Battery")
    }

    public static let unavailable = BatteryMetrics(isPresent: false)
}
