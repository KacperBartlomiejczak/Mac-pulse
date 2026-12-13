import AppKit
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

    public func collectProcessNetworkSamples() async -> [ProcessNetworkSample] {
        let runningApps: [pid_t: (name: String, path: String?)] = await MainActor.run {
            var map: [pid_t: (name: String, path: String?)] = [:]
            for app in NSWorkspace.shared.runningApplications {
                let pid = app.processIdentifier
                guard pid > 0 else { continue }
                let name = app.localizedName ?? app.bundleURL?.deletingPathExtension().lastPathComponent
                if let name, !name.isEmpty {
                    map[pid] = (name: name, path: app.bundleURL?.path)
                }
            }
            return map
        }

        return await Task.detached(priority: .utility) {
            let output = Self.runNettop()
            guard !output.isEmpty else { return [] }
            let totalsByPID = NettopOutputParser.parse(output)

            var samples: [ProcessNetworkSample] = []
            samples.reserveCapacity(totalsByPID.count)

            for (pid, totals) in totalsByPID where pid > 0 {
                let resolved = Self.resolveAppIdentity(for: pid, runningApps: runningApps)
                samples.append(
                    ProcessNetworkSample(
                        pid: pid,
                        appName: resolved.name,
                        appPath: resolved.path,
                        bytesIn: totals.bytesIn,
                        bytesOut: totals.bytesOut
                    )
                )
            }
            return samples
        }.value
    }

    private static func runNettop() -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/nettop")
        process.arguments = ["-P", "-L", "1", "-x", "-J", "bytes_in,bytes_out"]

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
        guard process.terminationStatus == 0 else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }

    private static func resolveAppIdentity(
        for pid: pid_t,
        runningApps: [pid_t: (name: String, path: String?)]
    ) -> (name: String, path: String?) {
        if let app = runningApps[pid] {
            return app
        }

        if let execPath = readProcessPath(pid: pid) {
            if let bundlePath = ProcessEntry.extractAppBundlePath(from: execPath) {
                let appName = URL(fileURLWithPath: bundlePath).deletingPathExtension().lastPathComponent
                if !appName.isEmpty {
                    return (name: appName, path: bundlePath)
                }
            }
            let binaryName = URL(fileURLWithPath: execPath).lastPathComponent
            if !binaryName.isEmpty {
                return (name: binaryName, path: execPath)
            }
        }

        if let procName = readProcessName(pid: pid), !procName.isEmpty {
            return (name: procName, path: nil)
        }

        return (name: "PID \(pid)", path: nil)
    }

    private static func readProcessName(pid: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: 256)
        let length = proc_name(pid, &buffer, UInt32(buffer.count))
        guard length > 0 else { return nil }
        let endIndex = buffer.firstIndex(of: 0) ?? buffer.endIndex
        let bytes = buffer[..<endIndex].map { UInt8(bitPattern: $0) }
        return String(decoding: bytes, as: UTF8.self)
    }

    private static func readProcessPath(pid: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: 4096)
        let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        guard length > 0 else { return nil }
        let endIndex = buffer.firstIndex(of: 0) ?? buffer.endIndex
        let bytes = buffer[..<endIndex].map { UInt8(bitPattern: $0) }
        return String(decoding: bytes, as: UTF8.self)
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
