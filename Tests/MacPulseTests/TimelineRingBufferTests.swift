import Foundation
import MacPulseCore
import Testing

@Suite("TimelineRingBuffer & TimelineStore")
struct TimelineRingBufferTests {
    private static func makeSample(
        at date: Date,
        cpu: Double,
        memory: Double = 50,
        batteryWatts: Double? = nil,
        cpuCulprit: String = "Xcode",
        culpritCPU: Double = 80,
        memoryCulprit: String = "Chrome",
        culpritMemoryGB: UInt64 = 4
    ) -> TimelineSample {
        let gib: UInt64 = 1_073_741_824
        return TimelineSample(
            timestamp: date,
            cpuPercent: cpu,
            memoryPercent: memory,
            memoryUsedBytes: 8 * gib,
            batteryPercent: 75,
            batteryDischargeWatts: batteryWatts,
            topCPUProcesses: [
                TimelineProcessAttribution(
                    pid: 101,
                    name: cpuCulprit,
                    cpuPercent: culpritCPU,
                    memoryBytes: 2 * gib,
                    isApplication: true
                )
            ],
            topMemoryProcesses: [
                TimelineProcessAttribution(
                    pid: 202,
                    name: memoryCulprit,
                    cpuPercent: 12,
                    memoryBytes: culpritMemoryGB * gib,
                    isApplication: true
                )
            ]
        )
    }

    @Test("Enforces maxSamples capacity and prunes entries older than maxAgeSeconds")
    func enforcesCapacityAndAgePruning() {
        var buffer = TimelineRingBuffer(maxSamples: 3, maxAgeSeconds: 3_600)
        let t0 = Date(timeIntervalSince1970: 100_000)

        buffer.append(Self.makeSample(at: t0, cpu: 10))
        buffer.append(Self.makeSample(at: t0.addingTimeInterval(60), cpu: 20))
        buffer.append(Self.makeSample(at: t0.addingTimeInterval(120), cpu: 30))
        buffer.append(Self.makeSample(at: t0.addingTimeInterval(180), cpu: 40))

        #expect(buffer.samples.count == 3)
        #expect(buffer.samples.map(\.cpuPercent) == [20, 30, 40])

        // Append a sample > 1h later -> older samples should be pruned
        buffer.append(Self.makeSample(at: t0.addingTimeInterval(4_000), cpu: 50))
        #expect(buffer.samples.count == 1)
        #expect(buffer.samples.first?.cpuPercent == 50)
    }

    @Test("Filters 1h vs 24h windows and finds nearest sample for scrubbing")
    func filtersTimeRangesAndFindsNearest() {
        var buffer = TimelineRingBuffer()
        let now = Date(timeIntervalSince1970: 200_000)
        let oldSample = Self.makeSample(at: now.addingTimeInterval(-7_200), cpu: 30) // 2h ago
        let recent1 = Self.makeSample(at: now.addingTimeInterval(-1_800), cpu: 60)   // 30m ago
        let recent2 = Self.makeSample(at: now.addingTimeInterval(-60), cpu: 85)      // 1m ago

        buffer.append(oldSample)
        buffer.append(recent1)
        buffer.append(recent2)

        #expect(buffer.samples(in: .oneHour, referenceDate: now).count == 2)
        #expect(buffer.samples(in: .twentyFourHours, referenceDate: now).count == 3)

        let nearest = buffer.nearestSample(
            to: now.addingTimeInterval(-1_750),
            in: .oneHour,
            referenceDate: now
        )
        #expect(nearest?.id == recent1.id)
    }

    @Test("Groups consecutive high-load samples into distinct spike events with peak culprit")
    func detectsGroupedSpikesAndCulprits() {
        var buffer = TimelineRingBuffer()
        let t0 = Date(timeIntervalSince1970: 300_000)

        buffer.append(Self.makeSample(at: t0, cpu: 20, cpuCulprit: "Idle"))
        // Spike 1 (peaks at 92% with swiftc)
        buffer.append(Self.makeSample(at: t0.addingTimeInterval(15), cpu: 80, cpuCulprit: "Xcode", culpritCPU: 75))
        buffer.append(Self.makeSample(at: t0.addingTimeInterval(30), cpu: 92, cpuCulprit: "swiftc", culpritCPU: 90))
        buffer.append(Self.makeSample(at: t0.addingTimeInterval(45), cpu: 78, cpuCulprit: "Xcode", culpritCPU: 70))
        // Recovery
        buffer.append(Self.makeSample(at: t0.addingTimeInterval(60), cpu: 25, cpuCulprit: "Finder", culpritCPU: 5))
        // Spike 2 (peaks at 88% with Docker)
        buffer.append(Self.makeSample(at: t0.addingTimeInterval(75), cpu: 88, cpuCulprit: "Docker", culpritCPU: 85))

        let spikes = buffer.detectSpikes(for: .cpu, in: .oneHour, referenceDate: t0.addingTimeInterval(90))
        #expect(spikes.count == 2)
        // Newest spike first
        #expect(spikes[0].culpritName == "Docker")
        #expect(spikes[0].peakValue == 88)
        #expect(spikes[1].culpritName == "swiftc")
        #expect(spikes[1].peakValue == 92)

        let culprits = buffer.topCulprits(for: .cpu, in: .oneHour, referenceDate: t0.addingTimeInterval(90))
        #expect(culprits.first?.name == "swiftc")
        #expect(culprits.first?.peakCPUPercent == 90)
    }

    @Test("Persists and reloads samples via TimelineStore while pruning expired entries")
    func persistsAndPrunesViaStore() {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("MacPulseTimelineTests-\(UUID().uuidString)", isDirectory: true)
        let fileURL = tempDir.appendingPathComponent("timeline.json")
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let store = TimelineStore(fileURL: fileURL)
        let now = Date(timeIntervalSince1970: 500_000)
        let expired = Self.makeSample(at: now.addingTimeInterval(-90_000), cpu: 40) // > 24h old
        let fresh = Self.makeSample(at: now.addingTimeInterval(-300), cpu: 72, cpuCulprit: "Safari")

        store.saveSamples([expired, fresh])
        let loaded = store.loadSamples(maxAgeSeconds: 86_400, now: now)

        #expect(loaded.count == 1)
        #expect(loaded.first?.id == fresh.id)
        #expect(loaded.first?.topCPUProcesses.first?.name == "Safari")
    }
}
