import Foundation
import MacPulseCore
import Testing

@Suite("NotchAlertEvaluator rules & cooldown")
struct NotchAlertEvaluatorTests {
    private static func makeSnapshot(
        cpuPercent: Double = 25,
        diskTotalGB: UInt64 = 500,
        diskFreeGB: UInt64 = 250,
        batteryPresent: Bool = true,
        batteryCharge: Double = 80,
        batteryCharging: Bool = false,
        batteryPluggedIn: Bool = false
    ) -> SystemSnapshot {
        let gib: UInt64 = 1_073_741_824
        let totalDisk = diskTotalGB * gib
        let freeDisk = min(diskFreeGB * gib, totalDisk)
        let usedDisk = totalDisk - freeDisk

        return SystemSnapshot(
            cpu: CPUMetrics(
                totalUsagePercent: cpuPercent,
                userPercent: cpuPercent * 0.75,
                systemPercent: cpuPercent * 0.25,
                idlePercent: max(0, 100 - cpuPercent),
                coreCount: 10
            ),
            memory: MemoryMetrics(
                totalBytes: 16 * gib,
                usedBytes: 8 * gib,
                activeBytes: 4 * gib,
                wiredBytes: 2 * gib,
                compressedBytes: 2 * gib,
                freeBytes: 8 * gib
            ),
            disk: DiskMetrics(
                totalBytes: totalDisk,
                usedBytes: usedDisk,
                freeBytes: freeDisk,
                readBytesPerSecond: 0,
                writeBytesPerSecond: 0
            ),
            network: .zero,
            battery: BatteryMetrics(
                isPresent: batteryPresent,
                chargePercent: batteryCharge,
                isCharging: batteryCharging,
                isPluggedIn: batteryPluggedIn
            )
        )
    }

    @Test("Triggers high CPU alert only after 15 seconds sustained above 90%")
    func highCPURequiresSustainedDuration() {
        var evaluator = NotchAlertEvaluator()
        let t0 = Date(timeIntervalSince1970: 1_000)
        let highCPU = Self.makeSnapshot(cpuPercent: 94)

        let atStart = evaluator.evaluate(snapshot: highCPU, now: t0)
        #expect(atStart.isEmpty)

        let at14s = evaluator.evaluate(snapshot: highCPU, now: t0.addingTimeInterval(14))
        #expect(at14s.isEmpty)

        let at15s = evaluator.evaluate(snapshot: highCPU, now: t0.addingTimeInterval(15))
        #expect(at15s.count == 1)
        #expect(at15s.first?.kind == .highCPU)
    }

    @Test("Resets sustained CPU timer when usage drops below threshold")
    func highCPUResetsOnDrop() {
        var evaluator = NotchAlertEvaluator()
        let t0 = Date(timeIntervalSince1970: 2_000)
        let highCPU = Self.makeSnapshot(cpuPercent: 95)
        let normalCPU = Self.makeSnapshot(cpuPercent: 45)

        _ = evaluator.evaluate(snapshot: highCPU, now: t0)
        _ = evaluator.evaluate(snapshot: highCPU, now: t0.addingTimeInterval(10))
        _ = evaluator.evaluate(snapshot: normalCPU, now: t0.addingTimeInterval(12))

        // Restart high CPU — should require a fresh 15s window.
        let restarted = evaluator.evaluate(snapshot: highCPU, now: t0.addingTimeInterval(14))
        #expect(restarted.isEmpty)

        let after10sMore = evaluator.evaluate(snapshot: highCPU, now: t0.addingTimeInterval(24))
        #expect(after10sMore.isEmpty)

        let after15sMore = evaluator.evaluate(snapshot: highCPU, now: t0.addingTimeInterval(29))
        #expect(after15sMore.first?.kind == .highCPU)
    }

    @Test("Triggers low disk space alert when free space drops below 10 GiB")
    func lowDiskSpaceTriggers() {
        var evaluator = NotchAlertEvaluator()
        let lowDisk = Self.makeSnapshot(diskTotalGB: 500, diskFreeGB: 6)

        let alerts = evaluator.evaluate(snapshot: lowDisk, now: Date(timeIntervalSince1970: 3_000))
        #expect(alerts.count == 1)
        #expect(alerts.first?.kind == .lowDiskSpace)
    }

    @Test("Triggers low battery alert only when discharging at or below 15%")
    func lowBatteryRespectsChargingState() {
        var evaluator = NotchAlertEvaluator()
        let now = Date(timeIntervalSince1970: 4_000)

        let dischargingLow = Self.makeSnapshot(batteryCharge: 12, batteryCharging: false, batteryPluggedIn: false)
        #expect(evaluator.evaluate(snapshot: dischargingLow, now: now).first?.kind == .lowBattery)

        let chargingLow = Self.makeSnapshot(batteryCharge: 12, batteryCharging: true, batteryPluggedIn: true)
        #expect(evaluator.evaluate(snapshot: chargingLow, now: now).isEmpty)

        let noBattery = Self.makeSnapshot(batteryPresent: false, batteryCharge: 0)
        #expect(evaluator.evaluate(snapshot: noBattery, now: now).isEmpty)
    }

    @Test("Orders simultaneous alerts by priority: unresponsive > battery > CPU > disk")
    func ordersAlertsByPriority() {
        var evaluator = NotchAlertEvaluator()
        let t0 = Date(timeIntervalSince1970: 5_000)
        let criticalAll = Self.makeSnapshot(
            cpuPercent: 96,
            diskTotalGB: 500,
            diskFreeGB: 4,
            batteryCharge: 10
        )

        _ = evaluator.evaluate(snapshot: criticalAll, unresponsiveApps: ["Xcode"], now: t0)
        let alerts = evaluator.evaluate(
            snapshot: criticalAll,
            unresponsiveApps: ["Xcode", "Simulator"],
            now: t0.addingTimeInterval(16)
        )

        #expect(alerts.map(\.kind) == [.unresponsiveApp, .lowBattery, .highCPU, .lowDiskSpace])
    }

    @Test("Respects dismiss cooldown and clears cooldown after recovery")
    func dismissCooldownAndRecovery() {
        var evaluator = NotchAlertEvaluator(
            thresholds: NotchAlertThresholds(dismissCooldownSeconds: 120)
        )
        let t0 = Date(timeIntervalSince1970: 6_000)
        let lowBattery = Self.makeSnapshot(batteryCharge: 12)
        let healthy = Self.makeSnapshot(batteryCharge: 80)

        #expect(evaluator.evaluate(snapshot: lowBattery, now: t0).count == 1)

        evaluator.dismiss(.lowBattery, at: t0)
        #expect(evaluator.evaluate(snapshot: lowBattery, now: t0.addingTimeInterval(60)).isEmpty)
        #expect(evaluator.evaluate(snapshot: lowBattery, now: t0.addingTimeInterval(121)).count == 1)

        // Dismiss again, then recover, then drop again -> should alert immediately after recovery.
        evaluator.dismiss(.lowBattery, at: t0.addingTimeInterval(121))
        #expect(evaluator.evaluate(snapshot: healthy, now: t0.addingTimeInterval(125)).isEmpty)
        #expect(evaluator.evaluate(snapshot: lowBattery, now: t0.addingTimeInterval(130)).count == 1)
    }
}
