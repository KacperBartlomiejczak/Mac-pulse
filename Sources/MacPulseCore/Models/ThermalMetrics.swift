import Foundation

public struct ThermalMetrics: Sendable, Equatable {
    public let state: ThermalStateLevel
    public let temperatureCelsius: Double?
    public let isLowPowerModeEnabled: Bool
    public let uptimeSeconds: TimeInterval
    public let sensors: [ThermalSensorReading]
    public let fans: [FanReading]

    public init(
        state: ThermalStateLevel = .nominal,
        temperatureCelsius: Double? = nil,
        isLowPowerModeEnabled: Bool = false,
        uptimeSeconds: TimeInterval = 0,
        sensors: [ThermalSensorReading] = [],
        fans: [FanReading] = []
    ) {
        self.state = state
        self.temperatureCelsius = temperatureCelsius
        self.isLowPowerModeEnabled = isLowPowerModeEnabled
        self.uptimeSeconds = max(uptimeSeconds, 0)
        self.sensors = sensors
        self.fans = fans
    }

    public var cpuTemperatureCelsius: Double? {
        sensors.first(where: { $0.category == .cpu })?.temperatureCelsius
    }

    public var gpuTemperatureCelsius: Double? {
        sensors.first(where: { $0.category == .gpu })?.temperatureCelsius
    }

    public var peakTemperatureCelsius: Double? {
        if let maxSensor = sensors.map(\.temperatureCelsius).max() {
            return maxSensor
        }
        return temperatureCelsius
    }

    public var maxFanRPM: Int? {
        fans.map(\.currentRPM).max()
    }

    public static let nominal = ThermalMetrics()
}
