import Foundation
import Testing
@testable import MacPulseCore

@Suite("ByteFormatter")
struct ByteFormatterTests {
    @Test("Formats bytes across binary units", arguments: [
        (UInt64(0), "0 B"),
        (UInt64(512), "512 B"),
        (UInt64(1024), "1.0 KB"),
        (UInt64(1_048_576), "1.0 MB"),
        (UInt64(16 * 1_073_741_824), "16.0 GB"),
        (UInt64(2 * 1_099_511_627_776), "2.0 TB")
    ])
    func formatBytes(input: UInt64, expected: String) {
        #expect(ByteFormatter.formatBytes(input) == expected)
    }

    @Test("Formats throughput rates with /s suffix and clamps negatives")
    func formatRates() {
        #expect(ByteFormatter.formatRate(0) == "0 B/s")
        #expect(ByteFormatter.formatRate(-500) == "0 B/s")
        #expect(ByteFormatter.formatRate(2_097_152) == "2.0 MB/s")
    }

    @Test("Formats percentages and clamps out-of-range values")
    func formatPercentages() {
        #expect(ByteFormatter.formatPercent(42.34) == "42.3%")
        #expect(ByteFormatter.formatPercent(42.34, decimals: 0) == "42%")
        #expect(ByteFormatter.formatPercent(-10) == "0.0%")
        #expect(ByteFormatter.formatPercent(150) == "100.0%")
    }
}
