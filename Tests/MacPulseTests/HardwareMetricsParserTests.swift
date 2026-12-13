import Foundation
import Testing
@testable import MacPulseCore

@Suite("Hardware Metrics Parsers (GPU, Battery, Thermal)")
struct HardwareMetricsParserTests {
    @Test("GPUMetricsParser extracts utilization and memory with fallbacks")
    func parsesGPUMetrics() {
        let stats: [String: Any] = [
            "Device Utilization %": NSNumber(value: 42.5),
            "In use system memory": NSNumber(value: UInt64(2_147_483_648))
        ]

        let metrics = GPUMetricsParser.parse(
            statistics: stats,
            deviceName: "Apple M3",
            totalMemoryBytes: 8_589_934_592
        )

        #expect(metrics.deviceName == "Apple M3")
        #expect(abs(metrics.utilizationPercent - 42.5) < 0.01)
        #expect(metrics.allocatedMemoryBytes == 2_147_483_648)
        #expect(abs(metrics.memoryUsagePercent - 25.0) < 0.01)
        #expect(metrics.loadLevel == .optimal)

        // Fallback to Renderer Utilization % and clamping
        let fallbackStats: [String: Any] = [
            "Renderer Utilization %": NSNumber(value: 115.0),
            "vramUsedBytes": NSNumber(value: UInt64(1_000))
        ]
        let clamped = GPUMetricsParser.parse(
            statistics: fallbackStats,
            deviceName: "",
            totalMemoryBytes: 2_000
        )
        #expect(clamped.deviceName == "GPU")
        #expect(clamped.utilizationPercent == 100.0)
        #expect(clamped.loadLevel == .critical)
        #expect(clamped.allocatedMemoryBytes == 1_000)
    }

    @Test("BatteryMetricsParser computes charge, health, signed watts, temperature, and time remaining")
    func parsesSmartBatteryProperties() throws {
        let properties: [String: Any] = [
            "CurrentCapacity": NSNumber(value: 76),
            "MaxCapacity": NSNumber(value: 100),
            "AppleRawMaxCapacity": NSNumber(value: 4500),
            "DesignCapacity": NSNumber(value: 5000),
            "CycleCount": NSNumber(value: 124),
            "IsCharging": NSNumber(value: false),
            "ExternalConnected": NSNumber(value: false),
            "Voltage": NSNumber(value: Int64(11_500)),       // 11.5 V
            "InstantAmperage": NSNumber(value: Int64(-800)), // -0.8 A -> -9.2 W
            "TimeRemaining": NSNumber(value: 215),
            "Temperature": NSNumber(value: 3140)             // 31.4 °C
        ]

        let battery = BatteryMetricsParser.parse(properties: properties)
        #expect(battery.isPresent == true)
        #expect(abs(battery.chargePercent - 76.0) < 0.01)
        #expect(abs(battery.healthPercent - 90.0) < 0.01)
        #expect(battery.cycleCount == 124)
        #expect(battery.isCharging == false)
        #expect(battery.isPluggedIn == false)
        #expect(battery.timeRemainingMinutes == 215)
        #expect(battery.loadLevel == .optimal)

        let watts = try #require(battery.powerWatts)
        #expect(abs(watts - (-9.2)) < 0.01)

        let temp = try #require(battery.temperatureCelsius)
        #expect(abs(temp - 31.4) < 0.01)
    }

    @Test("BatteryMetricsParser returns unavailable for empty properties and flags low battery")
    func handlesUnavailableAndLowBattery() {
        #expect(BatteryMetricsParser.parse(properties: [:]).isPresent == false)

        let criticalBattery = BatteryMetrics(
            isPresent: true,
            chargePercent: 12,
            isCharging: false,
            isPluggedIn: false
        )
        #expect(criticalBattery.loadLevel == .critical)

        let chargingLowBattery = BatteryMetrics(
            isPresent: true,
            chargePercent: 12,
            isCharging: true,
            isPluggedIn: true
        )
        #expect(chargingLowBattery.loadLevel == .optimal)
    }

    @Test("ThermalStateLevel maps ProcessInfo thermal states to semantic load levels")
    func mapsThermalStates() {
        #expect(ThermalStateLevel(processThermalState: .nominal).loadLevel == .optimal)
        #expect(ThermalStateLevel(processThermalState: .fair).loadLevel == .optimal)
        #expect(ThermalStateLevel(processThermalState: .serious).loadLevel == .elevated)
        #expect(ThermalStateLevel(processThermalState: .critical).loadLevel == .critical)
    }
}
