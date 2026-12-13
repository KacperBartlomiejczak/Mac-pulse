import Foundation

public struct SystemSnapshot: Sendable, Equatable {
    public let timestamp: Date
    public let cpu: CPUMetrics
    public let memory: MemoryMetrics
    public let disk: DiskMetrics
    public let network: NetworkMetrics
    public let gpu: GPUMetrics
    public let battery: BatteryMetrics
    public let thermal: ThermalMetrics

    public init(
        timestamp: Date = Date(),
        cpu: CPUMetrics,
        memory: MemoryMetrics,
        disk: DiskMetrics,
        network: NetworkMetrics,
        gpu: GPUMetrics = .zero,
        battery: BatteryMetrics = .unavailable,
        thermal: ThermalMetrics = .nominal
    ) {
        self.timestamp = timestamp
        self.cpu = cpu
        self.memory = memory
        self.disk = disk
        self.network = network
        self.gpu = gpu
        self.battery = battery
        self.thermal = thermal
    }
}
