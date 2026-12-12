import Foundation
import Testing
@testable import MacPulseCore

@Suite("NettopOutputParser")
struct NettopOutputParserTests {
    @Test("Parses standard nettop CSV output with dotted and spaced process names")
    func parsesStandardOutput() {
        let sample = """
        time,,bytes_in,bytes_out,
        09:15:00.123456,Safari.1234,1048576,204800,
        09:15:00.123456,com.apple.WebKit.Networking.881,524288,65536,
        09:15:00.123456,Google Chrome Helper (Renderer).4521,1000,500,
        """

        let parsed = NettopOutputParser.parse(sample)

        #expect(parsed.count == 3)
        #expect(parsed[1234] == ProcessNetworkTotals(bytesIn: 1_048_576, bytesOut: 204_800))
        #expect(parsed[881] == ProcessNetworkTotals(bytesIn: 524_288, bytesOut: 65_536))
        #expect(parsed[4521] == ProcessNetworkTotals(bytesIn: 1_000, bytesOut: 500))
    }

    @Test("Accumulates duplicate PID rows and ignores malformed lines")
    func accumulatesDuplicatesAndIgnoresInvalidRows() {
        let sample = """
        invalid header line
        ,Xcode.500,1000,250,
        ,Xcode.500,3000,750,
        ,BadProcess.notapid,100,200,
        ,MissingCols.999,100
        """

        let parsed = NettopOutputParser.parse(sample)

        #expect(parsed.count == 1)
        #expect(parsed[500] == ProcessNetworkTotals(bytesIn: 4_000, bytesOut: 1_000))
    }
}
