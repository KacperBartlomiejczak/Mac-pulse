import Foundation

public struct ThermalSensorReading: Identifiable, Sendable, Equatable {
    public let id: String
    public let name: String
    public let category: ThermalSensorCategory
    public let temperatureCelsius: Double

    public init(
        id: String,
        name: String,
        category: ThermalSensorCategory,
        temperatureCelsius: Double
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.temperatureCelsius = temperatureCelsius
    }

    public var loadLevel: ResourceLoadLevel {
        switch category {
        case .battery:
            if temperatureCelsius >= 45 {
                return .critical
            } else if temperatureCelsius >= 38 {
                return .elevated
            }
            return .optimal
        case .cpu, .gpu, .storage, .system:
            if temperatureCelsius >= 85 {
                return .critical
            } else if temperatureCelsius >= 65 {
                return .elevated
            }
            return .optimal
        }
    }
}
