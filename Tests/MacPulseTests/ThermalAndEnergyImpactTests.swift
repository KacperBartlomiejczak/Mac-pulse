import Foundation
import Testing
@testable import MacPulseCore

@Suite("Thermal Sensors, SMC Decoder, Memory Pressure & Energy Impact")
struct ThermalAndEnergyImpactTests {
    @Test("SMCSensorDecoder round-trips FourCC strings and decodes SMC numeric formats")
    func decodesSMCFormats() throws {
        let fltType = SMCSensorDecoder.fourCC("flt ")
        #expect(SMCSensorDecoder.fourCCString(fltType) == "flt ")

        // IEEE 754 little-endian float (Apple Silicon temperature & fan RPM)
        let floatVal: Float = 63.25
        let fltBytes = withUnsafeBytes(of: floatVal.bitPattern.littleEndian) { Array($0) }
        let decodedFloat = try #require(
            SMCSensorDecoder.decodeValue(dataType: fltType, dataSize: 4, bytes: fltBytes)
        )
        #expect(abs(decodedFloat - 63.25) < 0.001)

        // sp78 signed fixed-point 7.8 big-endian (45.5 °C = 45 * 256 + 128 = 11648 = 0x2D80)
        let sp78Type = SMCSensorDecoder.fourCC("sp78")
        let decodedSP78 = try #require(
            SMCSensorDecoder.decodeValue(dataType: sp78Type, dataSize: 2, bytes: [0x2D, 0x80])
        )
        #expect(abs(decodedSP78 - 45.5) < 0.001)

        // fpe2 unsigned fixed-point 14.2 big-endian (3200.0 RPM = 12800 = 0x3200)
        let fpe2Type = SMCSensorDecoder.fourCC("fpe2")
        let decodedFPE2 = try #require(
            SMCSensorDecoder.decodeValue(dataType: fpe2Type, dataSize: 2, bytes: [0x32, 0x00])
        )
        #expect(abs(decodedFPE2 - 3200.0) < 0.001)

        // ui8 fan count
        let ui8Type = SMCSensorDecoder.fourCC("ui8 ")
        let decodedUI8 = try #require(
            SMCSensorDecoder.decodeValue(dataType: ui8Type, dataSize: 1, bytes: [2])
        )
        #expect(decodedUI8 == 2.0)

        // Rejects unknown types or truncated buffers
        #expect(SMCSensorDecoder.decodeValue(dataType: SMCSensorDecoder.fourCC("xxxx"), dataSize: 4, bytes: [1, 2, 3, 4]) == nil)
        #expect(SMCSensorDecoder.decodeValue(dataType: fltType, dataSize: 4, bytes: [1, 2]) == nil)
    }

    @Test("SMCSensorDecoder validates plausible temperature and fan RPM bounds")
    func validatesPlausibleRanges() {
        #expect(SMCSensorDecoder.isPlausibleTemperature(48.2) == true)
        #expect(SMCSensorDecoder.isPlausibleTemperature(0.0) == false)
        #expect(SMCSensorDecoder.isPlausibleTemperature(160.0) == false)
        #expect(SMCSensorDecoder.isPlausibleTemperature(.nan) == false)

        #expect(SMCSensorDecoder.isPlausibleFanRPM(0) == true)
        #expect(SMCSensorDecoder.isPlausibleFanRPM(2450) == true)
        #expect(SMCSensorDecoder.isPlausibleFanRPM(-10) == false)
        #expect(SMCSensorDecoder.isPlausibleFanRPM(25_000) == false)
    }

    @Test("ThermalMetrics aggregates sensor readings and fan telemetry")
    func aggregatesThermalAndFanReadings() throws {
        let sensors = [
            ThermalSensorReading(id: "cpu", name: "CPU", category: .cpu, temperatureCelsius: 72.0),
            ThermalSensorReading(id: "gpu", name: "GPU", category: .gpu, temperatureCelsius: 88.5),
            ThermalSensorReading(id: "bat", name: "Battery", category: .battery, temperatureCelsius: 34.0)
        ]
        let fans = [
            FanReading(id: 0, name: "Fan 1", currentRPM: 2400, minRPM: 1200, maxRPM: 6000),
            FanReading(id: 1, name: "Fan 2", currentRPM: 3000, minRPM: 1200, maxRPM: 6000)
        ]

        let metrics = ThermalMetrics(
            state: .fair,
            temperatureCelsius: 34.0,
            sensors: sensors,
            fans: fans
        )

        #expect(metrics.cpuTemperatureCelsius == 72.0)
        #expect(metrics.gpuTemperatureCelsius == 88.5)
        #expect(metrics.peakTemperatureCelsius == 88.5)
        #expect(metrics.maxFanRPM == 3000)
        #expect(sensors[0].loadLevel == .elevated)
        #expect(sensors[1].loadLevel == .critical)
        #expect(sensors[2].loadLevel == .optimal)

        let fan1Speed = try #require(fans[0].speedPercent)
        #expect(abs(fan1Speed - 40.0) < 0.01)
        #expect(fans[0].loadLevel == .optimal)

        let fallback = ThermalMetrics(temperatureCelsius: 31.5)
        #expect(fallback.peakTemperatureCelsius == 31.5)
        #expect(fallback.maxFanRPM == nil)
    }

    @Test("MemoryPressureLevel maps Darwin kernel pressure levels and usage fallback")
    func mapsMemoryPressureLevels() {
        #expect(MemoryPressureLevel(kernelLevel: 1) == .normal)
        #expect(MemoryPressureLevel(kernelLevel: 2) == .warning)
        #expect(MemoryPressureLevel(kernelLevel: 4) == .critical)
        #expect(MemoryPressureLevel.normal.loadLevel == .optimal)
        #expect(MemoryPressureLevel.warning.loadLevel == .elevated)
        #expect(MemoryPressureLevel.critical.loadLevel == .critical)

        let autoCritical = MemoryMetrics(
            totalBytes: 100,
            usedBytes: 90,
            activeBytes: 50,
            wiredBytes: 20,
            compressedBytes: 20,
            freeBytes: 10
        )
        #expect(autoCritical.pressureLevel == .critical)
    }

    @Test("ProcessDeltaCalculator computes Energy Impact from CPU, wakeups, disk, and network")
    func computesProcessEnergyImpact() {
        let t0 = Date(timeIntervalSince1970: 1_000)
        let t1 = t0.addingTimeInterval(2.0)

        let previous = ProcessResourceSample(
            pid: 42,
            cpuTimeNanoseconds: 1_000_000_000,
            diskReadBytes: 0,
            diskWriteBytes: 0,
            networkInBytes: 0,
            networkOutBytes: 0,
            idleWakeups: 100,
            timestamp: t0
        )
        let current = ProcessResourceSample(
            pid: 42,
            cpuTimeNanoseconds: 1_500_000_000,   // +0.5s over 2s = 25% CPU
            diskReadBytes: 20 * 1_048_576,       // 10 MB/s -> +4.0 energy
            diskWriteBytes: 0,
            networkInBytes: 20 * 1_048_576,      // 10 MB/s -> +3.0 energy
            networkOutBytes: 0,
            idleWakeups: 300,                    // +100 wakeups/s -> +5.0 energy
            timestamp: t1
        )

        let delta = ProcessDeltaCalculator.calculate(previous: previous, current: current)
        #expect(abs(delta.cpuPercent - 25.0) < 0.01)
        #expect(abs(delta.wakeupsPerSecond - 100.0) < 0.01)
        #expect(abs(delta.energyImpact - 37.0) < 0.05)
    }

    @Test("ProcessesViewModel and ProcessGroupBuilder sort and aggregate by Energy Impact")
    @MainActor
    func sortsAndAggregatesEnergyImpact() async {
        let safariMain = ProcessEntry(
            pid: 100,
            parentPID: 1,
            name: "Safari",
            executablePath: "/Applications/Safari.app/Contents/MacOS/Safari",
            isApplication: true,
            isRegularApplication: true,
            cpuPercent: 5,
            energyImpact: 12.0
        )
        let safariTab = ProcessEntry(
            pid: 101,
            parentPID: 100,
            name: "WebContent",
            executablePath: "/Applications/Safari.app/Contents/XPCServices/WebContent",
            cpuPercent: 18,
            energyImpact: 33.5
        )
        let terminal = ProcessEntry(
            pid: 200,
            parentPID: 1,
            name: "Terminal",
            executablePath: "/System/Applications/Utilities/Terminal.app/Contents/MacOS/Terminal",
            isApplication: true,
            isRegularApplication: true,
            cpuPercent: 2,
            energyImpact: 4.0
        )

        let provider = StaticEnergyProcessProvider(entries: [terminal, safariMain, safariTab])
        let viewModel = ProcessesViewModel(processProvider: provider)
        await viewModel.refreshOnce()

        #expect(viewModel.topEnergyProcess?.pid == 101)

        viewModel.toggleSort(for: .energy)
        #expect(viewModel.sortField == .energy)
        #expect(viewModel.sortDirection == .descending)
        #expect(viewModel.filteredProcesses.map(\.pid) == [101, 100, 200])

        let groups = ProcessGroupBuilder.buildRunningApplicationGroups(
            from: [terminal, safariMain, safariTab],
            sortField: .energy,
            sortDirection: .descending
        )
        #expect(groups.count == 2)
        #expect(groups[0].mainProcess.pid == 100)
        #expect(abs(groups[0].totalEnergyImpact - 45.5) < 0.01)
    }
}

private struct StaticEnergyProcessProvider: ProcessMonitorProvider {
    let entries: [ProcessEntry]

    func collectProcesses() async -> [ProcessEntry] {
        entries
    }

    func terminateProcess(pid: pid_t, mode: ProcessTerminationMode) async -> Bool {
        false
    }
}
