import Foundation

public struct ThermalMetrics: Sendable, Equatable {
    public let state: ThermalStateLevel
    public let temperatureCelsius: Double?
    public let isLowPowerModeEnabled: Bool
    public let uptimeSeconds: TimeInterval

    public init(
        state: ThermalStateLevel = .nominal,
        temperatureCelsius: Double? = nil,
        isLowPowerModeEnabled: Bool = false,
        uptimeSeconds: TimeInterval = 0
    ) {
        self.state = state
        self.temperatureCelsius = temperatureCelsius
        self.isLowPowerModeEnabled = isLowPowerModeEnabled
        self.uptimeSeconds = max(uptimeSeconds, 0)
    }

    public static let nominal = ThermalMetrics()
}
