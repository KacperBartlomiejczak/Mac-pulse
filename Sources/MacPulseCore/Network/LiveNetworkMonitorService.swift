import CoreWLAN
import Darwin
import Foundation

public struct LiveNetworkMonitorService: NetworkMonitorProviding {
    public init() {}

    public func collectConnections() async -> [NetworkConnectionEntry] {
        await Task.detached(priority: .utility) {
            let output = Self.runLsof()
            return LsofConnectionParser.parse(output)
        }.value
    }

    public func collectWiFiStatus() async -> WiFiStatusInfo {
        await Task.detached(priority: .utility) {
            let interface = CWWiFiClient.shared().interface()
            let interfaceName = interface?.interfaceName ?? "en0"
            let localIP = Self.readLocalIPv4(preferredInterface: interfaceName)

            guard let interface else {
                return WiFiStatusInfo(
                    isConnected: localIP != nil,
                    interfaceName: interfaceName,
                    localIPv4: localIP
                )
            }

            let rssi = interface.rssiValue()
            let noise = interface.noiseMeasurement()
            let txRate = interface.transmitRate()
            let channel = interface.wlanChannel()?.channelNumber
            let isPowerOn = interface.powerOn()
            let hasSignal = isPowerOn && (rssi != 0 || txRate > 0)

            return WiFiStatusInfo(
                isConnected: hasSignal || localIP != nil,
                interfaceName: interfaceName,
                ssid: interface.ssid(),
                rssiDbm: hasSignal && rssi != 0 ? rssi : nil,
                noiseDbm: hasSignal && noise != 0 ? noise : nil,
                transmitRateMbps: hasSignal && txRate > 0 ? txRate : nil,
                channelNumber: hasSignal ? channel : nil,
                localIPv4: localIP
            )
        }.value
    }

    public func fetchPublicIP() async -> String? {
        guard let url = URL(string: "https://api.ipify.org") else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        request.setValue("MacPulse/1.0", forHTTPHeaderField: "User-Agent")

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode),
              let ip = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !ip.isEmpty,
              ip.count <= 45 else {
            return nil
        }
        return ip
    }

    private static func runLsof() -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/lsof")
        process.arguments = ["-i", "-n", "-P", "-F", "pcnPtT"]

        let stdoutPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
        } catch {
            return ""
        }

        let data = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return String(data: data, encoding: .utf8) ?? ""
    }

    private static func readLocalIPv4(preferredInterface: String) -> String? {
        var ifaddrPointer: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddrPointer) == 0, let first = ifaddrPointer else {
            return nil
        }
        defer { freeifaddrs(ifaddrPointer) }

        var fallbackIP: String?
        var cursor: UnsafeMutablePointer<ifaddrs>? = first

        while let current = cursor {
            let interface = current.pointee
            let flags = Int32(interface.ifa_flags)
            let isUp = (flags & (IFF_UP | IFF_RUNNING)) == (IFF_UP | IFF_RUNNING)
            let isLoopback = (flags & IFF_LOOPBACK) != 0

            if isUp, !isLoopback, let addr = interface.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET) {
                let name = String(cString: interface.ifa_name)
                var hostBuffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                let result = getnameinfo(
                    addr,
                    socklen_t(addr.pointee.sa_len),
                    &hostBuffer,
                    socklen_t(hostBuffer.count),
                    nil,
                    0,
                    NI_NUMERICHOST
                )
                if result == 0 {
                    let ip = hostBuffer.withUnsafeBufferPointer { buffer in
                        buffer.baseAddress.map { String(cString: $0) } ?? ""
                    }
                    if !ip.isEmpty {
                        if name == preferredInterface {
                            return ip
                        }
                        if fallbackIP == nil {
                            fallbackIP = ip
                        }
                    }
                }
            }
            cursor = interface.ifa_next
        }

        return fallbackIP
    }
}
