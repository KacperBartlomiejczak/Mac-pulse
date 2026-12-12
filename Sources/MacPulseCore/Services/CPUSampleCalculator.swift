import Foundation

public enum CPUSampleCalculator {
    public static func calculate(
        previous: [CPUTickSample]?,
        current: [CPUTickSample]
    ) -> CPUMetrics {
        guard !current.isEmpty else {
            return .zero
        }

        guard let previous, previous.count == current.count else {
            return CPUMetrics(
                totalUsagePercent: 0,
                userPercent: 0,
                systemPercent: 0,
                idlePercent: 100,
                coreCount: current.count,
                perCoreUsagePercent: Array(repeating: 0, count: current.count)
            )
        }

        var totalUserDelta: UInt64 = 0
        var totalSystemDelta: UInt64 = 0
        var totalIdleDelta: UInt64 = 0
        var perCoreUsage: [Double] = []
        perCoreUsage.reserveCapacity(current.count)

        for index in current.indices {
            let prev = previous[index]
            let curr = current[index]

            let userDelta = delta(from: prev.user, to: curr.user) + delta(from: prev.nice, to: curr.nice)
            let systemDelta = delta(from: prev.system, to: curr.system)
            let idleDelta = delta(from: prev.idle, to: curr.idle)

            totalUserDelta += userDelta
            totalSystemDelta += systemDelta
            totalIdleDelta += idleDelta

            let coreTotal = userDelta + systemDelta + idleDelta
            if coreTotal > 0 {
                let coreUsed = Double(userDelta + systemDelta) / Double(coreTotal) * 100.0
                perCoreUsage.append(coreUsed)
            } else {
                perCoreUsage.append(0)
            }
        }

        let grandTotal = totalUserDelta + totalSystemDelta + totalIdleDelta
        guard grandTotal > 0 else {
            return CPUMetrics(
                totalUsagePercent: 0,
                userPercent: 0,
                systemPercent: 0,
                idlePercent: 100,
                coreCount: current.count,
                perCoreUsagePercent: perCoreUsage
            )
        }

        let totalDouble = Double(grandTotal)
        let userPercent = (Double(totalUserDelta) / totalDouble) * 100.0
        let systemPercent = (Double(totalSystemDelta) / totalDouble) * 100.0
        let idlePercent = (Double(totalIdleDelta) / totalDouble) * 100.0
        let totalUsage = userPercent + systemPercent

        return CPUMetrics(
            totalUsagePercent: totalUsage,
            userPercent: userPercent,
            systemPercent: systemPercent,
            idlePercent: idlePercent,
            coreCount: current.count,
            perCoreUsagePercent: perCoreUsage
        )
    }

    private static func delta(from previous: UInt64, to current: UInt64) -> UInt64 {
        current >= previous ? current - previous : 0
    }
}
