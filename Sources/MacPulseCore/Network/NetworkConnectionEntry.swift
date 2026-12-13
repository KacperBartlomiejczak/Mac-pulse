import Foundation

public struct NetworkConnectionEntry: Identifiable, Sendable, Equatable {
    public let id: String
    public let pid: pid_t
    public let processName: String
    public let protocolKind: NetworkProtocolKind
    public let localAddress: String
    public let localPort: Int?
    public let remoteHost: String
    public let remotePort: Int?
    public let state: NetworkConnectionState

    public init(
        pid: pid_t,
        processName: String,
        protocolKind: NetworkProtocolKind,
        localAddress: String,
        localPort: Int?,
        remoteHost: String,
        remotePort: Int?,
        state: NetworkConnectionState
    ) {
        self.pid = pid
        self.processName = processName
        self.protocolKind = protocolKind
        self.localAddress = localAddress
        self.localPort = localPort
        self.remoteHost = remoteHost
        self.remotePort = remotePort
        self.state = state
        self.id = "\(pid)|\(protocolKind.rawValue)|\(localAddress):\(localPort ?? 0)|\(remoteHost):\(remotePort ?? 0)|\(state.rawValue)"
    }

    public var formattedLocalEndpoint: String {
        if let localPort {
            return "\(localAddress):\(localPort)"
        }
        return localAddress
    }

    public var formattedRemoteEndpoint: String {
        if remoteHost.isEmpty {
            return "—"
        }
        if let remotePort {
            return "\(remoteHost):\(remotePort)"
        }
        return remoteHost
    }
}
