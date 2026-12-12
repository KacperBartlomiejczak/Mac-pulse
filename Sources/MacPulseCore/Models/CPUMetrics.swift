import Foundation

public struct CPUMetrics: Sendable, Equatable {
    public let totalUsagePercent: Double
    public let userPercent: Double
    public let systemPercent: Double
    public let idlePercent: Double
    public let coreCount: Int
    public let perCoreUsagePercent: [Double]

    public init(
        totalUsagePercent: Double,
        userPercent: Double,
        systemPercent: Double,
        idlePercent: Double,
        coreCount: Int,
        perCoreUsagePercent: [Double] = []
    ) {
        self.totalUsagePercent = min(max(totalUsagePercent, 0), 100)
        self.userPercent = min(max(userPercent, 0), 100)
        self.systemPercent = min(max(systemPercent, 0), 100)
        self.idlePercent = min(max(idlePercent, 0), 100)
        self.coreCount = max(coreCount, 0)
        self.perCoreUsagePercent = perCoreUsagePercent.map { min(max($0, 0), 100) }
    }

    public var loadLevel: ResourceLoadLevel {
        ResourceLoadLevel.from(percentage: totalUsagePercent)
    }

    public static let zero = CPUMetrics(
        totalUsagePercent: 0,
        userPercent: 0,
        systemPercent: 0,
        idlePercent: 100,
        coreCount: 0,
        perCoreUsagePercent: []
    )
}
