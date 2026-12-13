import Foundation
import MacPulseCore
import Testing

@Suite("LsofConnectionParser")
struct LsofConnectionParserTests {
    @Test("Parses IPv4, IPv6, TCP LISTEN/ESTABLISHED, and UDP sockets from lsof -F output")
    func parsesMachineReadableLsofOutput() {
        let sample = """
        p1234
        cSafari
        f12
        PTCP
        n192.168.1.42:54321->140.82.121.4:443
        TST=ESTABLISHED
        f14
        PTCP
        n[::1]:55110->[::1]:8080
        TST=CLOSE_WAIT
        p5678
        cnode
        f20
        PTCP
        n*:3000
        TST=LISTEN
        f21
        PUDP
        n*:5353
        """

        let entries = LsofConnectionParser.parse(sample)
        #expect(entries.count == 4)

        // ESTABLISHED connections are sorted first
        #expect(entries[0].processName == "Safari")
        #expect(entries[0].pid == 1234)
        #expect(entries[0].protocolKind == .tcp)
        #expect(entries[0].localAddress == "192.168.1.42")
        #expect(entries[0].localPort == 54321)
        #expect(entries[0].remoteHost == "140.82.121.4")
        #expect(entries[0].remotePort == 443)
        #expect(entries[0].state == .established)

        let ipv6 = entries.first(where: { $0.remoteHost == "::1" })
        #expect(ipv6?.localAddress == "::1")
        #expect(ipv6?.localPort == 55110)
        #expect(ipv6?.remotePort == 8080)
        #expect(ipv6?.state == .closeWait)

        let listen = entries.first(where: { $0.processName == "node" && $0.protocolKind == .tcp })
        #expect(listen?.localAddress == "*")
        #expect(listen?.localPort == 3000)
        #expect(listen?.remoteHost == "")
        #expect(listen?.state == .listen)

        let udp = entries.first(where: { $0.protocolKind == .udp })
        #expect(udp?.localPort == 5353)
    }

    @Test("Deduplicates identical socket records and ignores empty input")
    func deduplicatesAndHandlesEmpty() {
        let duplicate = """
        p100
        cChrome
        f10
        PTCP
        n10.0.0.5:50000->1.1.1.1:443
        TST=ESTABLISHED
        f11
        PTCP
        n10.0.0.5:50000->1.1.1.1:443
        TST=ESTABLISHED
        """

        #expect(LsofConnectionParser.parse(duplicate).count == 1)
        #expect(LsofConnectionParser.parse("").isEmpty)
    }
}
