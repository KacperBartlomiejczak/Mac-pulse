import Foundation

public struct FanReading: Identifiable, Sendable, Equatable {
    public let id: Int
    public let name: String
    public let currentRPM: Int
    public let minRPM: Int?
    public let maxRPM: Int?

    public init(
        id: Int,
        name: String,
        currentRPM: Int,
        minRPM: Int? = nil,
        maxRPM: Int? = nil
    ) {
        self.id = id
        self.name = name
        self.currentRPM = max(currentRPM, 0)
        self.minRPM = minRPM.map { max($0, 0) }
        self.maxRPM = maxRPM.map { max($0, 0) }
    }

    public var speedPercent: Double? {
        guard let maxRPM, maxRPM > 0 else { return nil }
        let ratio = (Double(currentRPM) / Double(maxRPM)) * 100.0
        return min(max(ratio, 0), 100)
    }

    public var loadLevel: ResourceLoadLevel {
        guard let speedPercent else {
            if currentRPM >= 4500 {
                return .critical
            } else if currentRPM >= 2800 {
                return .elevated
            }
            return .optimal
        }
        return ResourceLoadLevel.from(percentage: speedPercent)
    }
}
