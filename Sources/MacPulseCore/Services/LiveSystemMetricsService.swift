import Darwin
import Foundation
import IOKit
import Metal

public actor LiveSystemMetricsService: SystemMetricsProvider {
    private var previousCPUTicks: [CPUTickSample]?
    private var previousDiskTotals: (read: UInt64, write: UInt64, timestamp: Date)?
    private var previousNetworkTotals: (received: UInt64, sent: UInt64, timestamp: Date)?
    private let gpuDeviceName: String
    private let gpuRecommendedMemoryBytes: UInt64

    public init() {
        if let device = MTLCreateSystemDefaultDevice() {
            self.gpuDeviceName = device.name
            self.gpuRecommendedMemoryBytes = device.recommendedMaxWorkingSetSize
        } else {
            self.gpuDeviceName = "GPU"
            self.gpuRecommendedMemoryBytes = 0
        }
    }

    public func collectSnapshot() async -> SystemSnapshot {
        let now = Date()
        let cpu = readCPUMetrics()
        let memory = readMemoryMetrics()
        let disk = readDiskMetrics(now: now)
        let network = readNetworkMetrics(now: now)
        let gpu = readGPUMetrics()
        let battery = readBatteryMetrics()
        let thermal = readThermalMetrics(temperatureCelsius: battery.temperatureCelsius)

        return SystemSnapshot(
            timestamp: now,
            cpu: cpu,
            memory: memory,
            disk: disk,
            network: network,
            gpu: gpu,
            battery: battery,
            thermal: thermal
        )
    }

    // MARK: - CPU (Mach host_processor_info)

    private func readCPUMetrics() -> CPUMetrics {
        var processorCount: natural_t = 0
        var cpuInfo: processor_info_array_t?
        var cpuInfoCount: mach_msg_type_number_t = 0

        let result = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &processorCount,
            &cpuInfo,
            &cpuInfoCount
        )

        guard result == KERN_SUCCESS, let cpuInfo else {
            return .zero
        }

        defer {
            let size = vm_size_t(cpuInfoCount) * vm_size_t(MemoryLayout<integer_t>.stride)
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: cpuInfo), size)
        }

        let coreCount = Int(processorCount)
        let stride = Int(CPU_STATE_MAX)
        var currentTicks: [CPUTickSample] = []
        currentTicks.reserveCapacity(coreCount)

        for core in 0..<coreCount {
            let base = core * stride
            let user = UInt64(UInt32(bitPattern: cpuInfo[base + Int(CPU_STATE_USER)]))
            let system = UInt64(UInt32(bitPattern: cpuInfo[base + Int(CPU_STATE_SYSTEM)]))
            let idle = UInt64(UInt32(bitPattern: cpuInfo[base + Int(CPU_STATE_IDLE)]))
            let nice = UInt64(UInt32(bitPattern: cpuInfo[base + Int(CPU_STATE_NICE)]))
            currentTicks.append(CPUTickSample(user: user, system: system, idle: idle, nice: nice))
        }

        let metrics = CPUSampleCalculator.calculate(previous: previousCPUTicks, current: currentTicks)
        previousCPUTicks = currentTicks
        return metrics
    }

    // MARK: - RAM (Mach host_statistics64)

    private func readMemoryMetrics() -> MemoryMetrics {
        let totalMemory = ProcessInfo.processInfo.physicalMemory
        var vmStats = vm_statistics64()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride
        )

        let result = withUnsafeMutablePointer(to: &vmStats) { statsPointer in
            statsPointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPointer in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPointer, &count)
            }
        }

        guard result == KERN_SUCCESS else {
            return MemoryMetrics(
                totalBytes: totalMemory,
                usedBytes: 0,
                activeBytes: 0,
                wiredBytes: 0,
                compressedBytes: 0,
                freeBytes: totalMemory
            )
        }

        var pageSizeValue: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSizeValue)
        let pageSize = UInt64(pageSizeValue)
        let active = UInt64(vmStats.active_count) * pageSize
        let wired = UInt64(vmStats.wire_count) * pageSize
        let compressed = UInt64(vmStats.compressor_page_count) * pageSize
        let used = min(active + wired + compressed, totalMemory)
        let free = totalMemory >= used ? totalMemory - used : 0
        let pressure = readMemoryPressureLevel(usedBytes: used, totalBytes: totalMemory)

        return MemoryMetrics(
            totalBytes: totalMemory,
            usedBytes: used,
            activeBytes: active,
            wiredBytes: wired,
            compressedBytes: compressed,
            freeBytes: free,
            pressureLevel: pressure
        )
    }

    private func readMemoryPressureLevel(usedBytes: UInt64, totalBytes: UInt64) -> MemoryPressureLevel {
        var kernelLevel: Int32 = 0
        var size = MemoryLayout<Int32>.stride
        let status = sysctlbyname("kern.memorystatus_vm_pressure_level", &kernelLevel, &size, nil, 0)
        if status == 0, kernelLevel > 0 {
            return MemoryPressureLevel(kernelLevel: kernelLevel)
        }
        let usagePercent = totalBytes > 0 ? (Double(usedBytes) / Double(totalBytes)) * 100.0 : 0
        return MemoryPressureLevel.from(usagePercent: usagePercent)
    }

    // MARK: - Disk (Volume Capacity + IOKit IOBlockStorageDriver)

    private func readDiskMetrics(now: Date) -> DiskMetrics {
        let rootURL = URL(fileURLWithPath: "/")
        let values = try? rootURL.resourceValues(forKeys: [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey
        ])

        let totalBytes = UInt64(max(values?.volumeTotalCapacity ?? 0, 0))
        let availableBytes: UInt64
        if let important = values?.volumeAvailableCapacityForImportantUsage, important >= 0 {
            availableBytes = UInt64(important)
        } else {
            availableBytes = UInt64(max(values?.volumeAvailableCapacity ?? 0, 0))
        }
        let usedBytes = totalBytes >= availableBytes ? totalBytes - availableBytes : 0

        let ioTotals = readDiskIOTotals()
        var readRate: Double = 0
        var writeRate: Double = 0

        if let previous = previousDiskTotals {
            let elapsed = now.timeIntervalSince(previous.timestamp)
            if elapsed > 0.05 {
                let readDelta = ioTotals.read >= previous.read ? ioTotals.read - previous.read : 0
                let writeDelta = ioTotals.write >= previous.write ? ioTotals.write - previous.write : 0
                readRate = Double(readDelta) / elapsed
                writeRate = Double(writeDelta) / elapsed
            }
        }
        previousDiskTotals = (ioTotals.read, ioTotals.write, now)

        return DiskMetrics(
            totalBytes: totalBytes,
            usedBytes: usedBytes,
            freeBytes: availableBytes,
            readBytesPerSecond: readRate,
            writeBytesPerSecond: writeRate
        )
    }

    private func readDiskIOTotals() -> (read: UInt64, write: UInt64) {
        var iterator: io_iterator_t = 0
        guard let matching = IOServiceMatching("IOBlockStorageDriver") else {
            return (0, 0)
        }

        let status = IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator)
        guard status == KERN_SUCCESS else {
            return (0, 0)
        }
        defer { IOObjectRelease(iterator) }

        var totalRead: UInt64 = 0
        var totalWrite: UInt64 = 0

        var service = IOIteratorNext(iterator)
        while service != 0 {
            defer {
                IOObjectRelease(service)
                service = IOIteratorNext(iterator)
            }

            var propertiesRef: Unmanaged<CFMutableDictionary>?
            let propResult = IORegistryEntryCreateCFProperties(
                service,
                &propertiesRef,
                kCFAllocatorDefault,
                0
            )

            guard propResult == KERN_SUCCESS,
                  let properties = propertiesRef?.takeRetainedValue() as? [String: Any],
                  let stats = properties["Statistics"] as? [String: Any]
            else {
                continue
            }

            if let bytesRead = stats["Bytes (Read)"] as? NSNumber {
                totalRead += bytesRead.uint64Value
            }
            if let bytesWritten = stats["Bytes (Write)"] as? NSNumber {
                totalWrite += bytesWritten.uint64Value
            }
        }

        return (totalRead, totalWrite)
    }

    // MARK: - Network (BSD getifaddrs)

    private func readNetworkMetrics(now: Date) -> NetworkMetrics {
        let totals = readNetworkInterfaceTotals()
        var downloadRate: Double = 0
        var uploadRate: Double = 0

        if let previous = previousNetworkTotals {
            let elapsed = now.timeIntervalSince(previous.timestamp)
            if elapsed > 0.05 {
                let downDelta = totals.received >= previous.received ? totals.received - previous.received : 0
                let upDelta = totals.sent >= previous.sent ? totals.sent - previous.sent : 0
                downloadRate = Double(downDelta) / elapsed
                uploadRate = Double(upDelta) / elapsed
            }
        }
        previousNetworkTotals = (totals.received, totals.sent, now)

        return NetworkMetrics(
            downloadBytesPerSecond: downloadRate,
            uploadBytesPerSecond: uploadRate,
            totalReceivedBytes: totals.received,
            totalSentBytes: totals.sent
        )
    }

    private func readNetworkInterfaceTotals() -> (received: UInt64, sent: UInt64) {
        var ifaddrPointer: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddrPointer) == 0, let firstAddr = ifaddrPointer else {
            return (0, 0)
        }
        defer { freeifaddrs(ifaddrPointer) }

        var totalReceived: UInt64 = 0
        var totalSent: UInt64 = 0

        var cursor: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let addr = cursor {
            defer { cursor = addr.pointee.ifa_next }

            let flags = Int32(addr.pointee.ifa_flags)
            let isUp = (flags & IFF_UP) != 0
            let isRunning = (flags & IFF_RUNNING) != 0
            let isLoopback = (flags & IFF_LOOPBACK) != 0

            guard isUp, isRunning, !isLoopback,
                  let ifaAddr = addr.pointee.ifa_addr,
                  ifaAddr.pointee.sa_family == UInt8(AF_LINK),
                  let dataPointer = addr.pointee.ifa_data
            else {
                continue
            }

            let name = String(cString: addr.pointee.ifa_name)
            guard name.hasPrefix("en") || name.hasPrefix("utun") || name.hasPrefix("bridge") else {
                continue
            }

            let networkData = dataPointer.assumingMemoryBound(to: if_data.self).pointee
            totalReceived += UInt64(networkData.ifi_ibytes)
            totalSent += UInt64(networkData.ifi_obytes)
        }

        return (totalReceived, totalSent)
    }

    // MARK: - GPU (IOKit IOAccelerator + Metal)

    private func readGPUMetrics() -> GPUMetrics {
        var iterator: io_iterator_t = 0
        guard let matching = IOServiceMatching("IOAccelerator") else {
            return GPUMetrics(
                deviceName: gpuDeviceName,
                utilizationPercent: 0,
                allocatedMemoryBytes: 0,
                totalMemoryBytes: gpuRecommendedMemoryBytes
            )
        }

        let status = IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iterator)
        guard status == KERN_SUCCESS else {
            return GPUMetrics(
                deviceName: gpuDeviceName,
                utilizationPercent: 0,
                allocatedMemoryBytes: 0,
                totalMemoryBytes: gpuRecommendedMemoryBytes
            )
        }
        defer { IOObjectRelease(iterator) }

        var bestMetrics: GPUMetrics?
        var service = IOIteratorNext(iterator)
        while service != 0 {
            defer {
                IOObjectRelease(service)
                service = IOIteratorNext(iterator)
            }

            var propertiesRef: Unmanaged<CFMutableDictionary>?
            let propResult = IORegistryEntryCreateCFProperties(
                service,
                &propertiesRef,
                kCFAllocatorDefault,
                0
            )

            guard propResult == KERN_SUCCESS,
                  let properties = propertiesRef?.takeRetainedValue() as? [String: Any],
                  let stats = properties["PerformanceStatistics"] as? [String: Any]
            else {
                continue
            }

            let parsed = GPUMetricsParser.parse(
                statistics: stats,
                deviceName: gpuDeviceName,
                totalMemoryBytes: gpuRecommendedMemoryBytes
            )

            if let existing = bestMetrics {
                if parsed.utilizationPercent > existing.utilizationPercent
                    || (parsed.utilizationPercent == existing.utilizationPercent && parsed.allocatedMemoryBytes > existing.allocatedMemoryBytes) {
                    bestMetrics = parsed
                }
            } else {
                bestMetrics = parsed
            }
        }

        return bestMetrics ?? GPUMetrics(
            deviceName: gpuDeviceName,
            utilizationPercent: 0,
            allocatedMemoryBytes: 0,
            totalMemoryBytes: gpuRecommendedMemoryBytes
        )
    }

    // MARK: - Battery (IOKit AppleSmartBattery)

    private func readBatteryMetrics() -> BatteryMetrics {
        guard let matching = IOServiceMatching("AppleSmartBattery") else {
            return .unavailable
        }

        let service = IOServiceGetMatchingService(kIOMainPortDefault, matching)
        guard service != 0 else {
            return .unavailable
        }
        defer { IOObjectRelease(service) }

        var propertiesRef: Unmanaged<CFMutableDictionary>?
        let propResult = IORegistryEntryCreateCFProperties(
            service,
            &propertiesRef,
            kCFAllocatorDefault,
            0
        )

        guard propResult == KERN_SUCCESS,
              let properties = propertiesRef?.takeRetainedValue() as? [String: Any]
        else {
            return .unavailable
        }

        return BatteryMetricsParser.parse(properties: properties)
    }

    // MARK: - Thermal, SMC Sensors & Uptime

    private func readThermalMetrics(temperatureCelsius: Double?) -> ThermalMetrics {
        let info = ProcessInfo.processInfo
        let smcSnapshot = SMCHardwareSensorReader.readSnapshot(fallbackBatteryTemperature: temperatureCelsius)
        return ThermalMetrics(
            state: ThermalStateLevel(processThermalState: info.thermalState),
            temperatureCelsius: temperatureCelsius,
            isLowPowerModeEnabled: info.isLowPowerModeEnabled,
            uptimeSeconds: info.systemUptime,
            sensors: smcSnapshot.sensors,
            fans: smcSnapshot.fans
        )
    }
}
