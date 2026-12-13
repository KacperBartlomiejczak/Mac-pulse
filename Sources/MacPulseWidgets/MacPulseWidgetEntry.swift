import Foundation
import MacPulseCore
import WidgetKit

struct MacPulseWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: SystemSnapshot

    static let placeholder = MacPulseWidgetEntry(
        date: Date(),
        snapshot: SystemSnapshot(
            cpu: CPUMetrics(
                totalUsagePercent: 24.5,
                userPercent: 18.0,
                systemPercent: 6.5,
                idlePercent: 75.5,
                coreCount: 8
            ),
            memory: MemoryMetrics(
                totalBytes: 16 * 1_073_741_824,
                usedBytes: 9_663_676_416,
                activeBytes: 5_368_709_120,
                wiredBytes: 2_147_483_648,
                compressedBytes: 2_147_483_648,
                freeBytes: 6_442_450_944
            ),
            disk: DiskMetrics(
                totalBytes: 512_000_000_000,
                usedBytes: 215_000_000_000,
                freeBytes: 297_000_000_000,
                readBytesPerSecond: 14_500_000,
                writeBytesPerSecond: 4_200_000
            ),
            network: NetworkMetrics(
                downloadBytesPerSecond: 3_400_000,
                uploadBytesPerSecond: 420_000,
                totalReceivedBytes: 3_800_000_000,
                totalSentBytes: 420_000_000
            )
        )
    )
}
