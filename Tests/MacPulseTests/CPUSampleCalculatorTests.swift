import Foundation
import Testing
@testable import MacPulseCore

@Suite("CPUSampleCalculator")
struct CPUSampleCalculatorTests {
    @Test("Returns zero usage with core count on initial sample")
    func initialSampleReturnsZeroUsage() {
        let current = [
            CPUTickSample(user: 100, system: 50, idle: 850),
            CPUTickSample(user: 200, system: 100, idle: 700)
        ]

        let metrics = CPUSampleCalculator.calculate(previous: nil, current: current)

        #expect(metrics.coreCount == 2)
        #expect(metrics.totalUsagePercent == 0)
        #expect(metrics.idlePercent == 100)
        #expect(metrics.perCoreUsagePercent == [0, 0])
    }

    @Test("Calculates user, system, idle and per-core percentages from tick deltas")
    func calculatesDeltasAccurately() throws {
        let previous = [
            CPUTickSample(user: 100, system: 100, idle: 800),
            CPUTickSample(user: 200, system: 100, idle: 700)
        ]
        let current = [
            // Core 0 delta: user 50, system 10, idle 40 => 60% used
            CPUTickSample(user: 150, system: 110, idle: 840),
            // Core 1 delta: user 20, system 0, idle 80 => 20% used
            CPUTickSample(user: 220, system: 100, idle: 780)
        ]

        let metrics = CPUSampleCalculator.calculate(previous: previous, current: current)

        #expect(metrics.coreCount == 2)
        #expect(abs(metrics.userPercent - 35.0) < 0.01)
        #expect(abs(metrics.systemPercent - 5.0) < 0.01)
        #expect(abs(metrics.totalUsagePercent - 40.0) < 0.01)
        #expect(abs(metrics.idlePercent - 60.0) < 0.01)

        let firstCore = try #require(metrics.perCoreUsagePercent.first)
        let secondCore = try #require(metrics.perCoreUsagePercent.last)
        #expect(abs(firstCore - 60.0) < 0.01)
        #expect(abs(secondCore - 20.0) < 0.01)
    }

    @Test("Handles empty or unchanged ticks safely without division by zero")
    func handlesZeroDeltaAndEmptyInput() {
        #expect(CPUSampleCalculator.calculate(previous: nil, current: []) == .zero)

        let same = [CPUTickSample(user: 100, system: 20, idle: 500)]
        let metrics = CPUSampleCalculator.calculate(previous: same, current: same)
        #expect(metrics.totalUsagePercent == 0)
        #expect(metrics.idlePercent == 100)
    }
}
