import Foundation
import Testing
@testable import MacPulseCore

@Suite("ProcessDeltaCalculator")
struct ProcessDeltaCalculatorTests {
    @Test("Returns zero when there is no previous sample")
    func returnsZeroWithoutPreviousSample() {
        let now = Date(timeIntervalSince1970: 1_000)
        let current = ProcessResourceSample(
            pid: 42,
            cpuTimeNanoseconds: 500_000_000,
            diskReadBytes: 1_024,
            diskWriteBytes: 2_048,
            networkInBytes: 4_096,
            networkOutBytes: 8_192,
            timestamp: now
        )

        let result = ProcessDeltaCalculator.calculate(previous: nil, current: current)
        #expect(result == .zero)
    }

    @Test("Returns zero when PIDs do not match or elapsed time is non-positive")
    func returnsZeroOnMismatchedPIDOrZeroElapsed() {
        let t0 = Date(timeIntervalSince1970: 1_000)
        let previous = ProcessResourceSample(
            pid: 10,
            cpuTimeNanoseconds: 100_000_000,
            diskReadBytes: 100,
            diskWriteBytes: 100,
            networkInBytes: 100,
            networkOutBytes: 100,
            timestamp: t0
        )
        let differentPID = ProcessResourceSample(
            pid: 11,
            cpuTimeNanoseconds: 500_000_000,
            diskReadBytes: 500,
            diskWriteBytes: 500,
            networkInBytes: 500,
            networkOutBytes: 500,
            timestamp: t0.addingTimeInterval(2)
        )
        let sameTimestamp = ProcessResourceSample(
            pid: 10,
            cpuTimeNanoseconds: 500_000_000,
            diskReadBytes: 500,
            diskWriteBytes: 500,
            networkInBytes: 500,
            networkOutBytes: 500,
            timestamp: t0
        )

        #expect(ProcessDeltaCalculator.calculate(previous: previous, current: differentPID) == .zero)
        #expect(ProcessDeltaCalculator.calculate(previous: previous, current: sameTimestamp) == .zero)
    }

    @Test("Calculates multi-core CPU percent and I/O byte rates accurately")
    func calculatesRatesAccurately() {
        let t0 = Date(timeIntervalSince1970: 1_000)
        let t1 = t0.addingTimeInterval(2.0)

        let previous = ProcessResourceSample(
            pid: 100,
            cpuTimeNanoseconds: 1_000_000_000,
            diskReadBytes: 10_000,
            diskWriteBytes: 20_000,
            networkInBytes: 100_000,
            networkOutBytes: 50_000,
            timestamp: t0
        )
        // 3.0 seconds of CPU time over 2.0 wall seconds => 150% CPU
        let current = ProcessResourceSample(
            pid: 100,
            cpuTimeNanoseconds: 4_000_000_000,
            diskReadBytes: 14_000,
            diskWriteBytes: 30_000,
            networkInBytes: 120_000,
            networkOutBytes: 56_000,
            timestamp: t1
        )

        let result = ProcessDeltaCalculator.calculate(previous: previous, current: current)
        #expect(abs(result.cpuPercent - 150.0) < 0.001)
        #expect(abs(result.diskReadBytesPerSecond - 2_000.0) < 0.001)
        #expect(abs(result.diskWriteBytesPerSecond - 5_000.0) < 0.001)
        #expect(abs(result.networkDownloadBytesPerSecond - 10_000.0) < 0.001)
        #expect(abs(result.networkUploadBytesPerSecond - 3_000.0) < 0.001)
    }

    @Test("Handles counter resets safely without underflow")
    func handlesCounterResets() {
        let t0 = Date(timeIntervalSince1970: 1_000)
        let previous = ProcessResourceSample(
            pid: 77,
            cpuTimeNanoseconds: 9_000_000_000,
            diskReadBytes: 9_000,
            diskWriteBytes: 8_000,
            networkInBytes: 7_000,
            networkOutBytes: 6_000,
            timestamp: t0
        )
        let current = ProcessResourceSample(
            pid: 77,
            cpuTimeNanoseconds: 1_000_000_000,
            diskReadBytes: 500,
            diskWriteBytes: 400,
            networkInBytes: 300,
            networkOutBytes: 200,
            timestamp: t0.addingTimeInterval(2.0)
        )

        let result = ProcessDeltaCalculator.calculate(previous: previous, current: current)
        #expect(result == .zero)
    }
}
