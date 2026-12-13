import Foundation

public enum NetworkConnectionState: String, Sendable, Equatable {
    case established = "ESTABLISHED"
    case listen = "LISTEN"
    case closeWait = "CLOSE_WAIT"
    case timeWait = "TIME_WAIT"
    case synSent = "SYN_SENT"
    case other = "ACTIVE"

    public init(rawToken: String) {
        switch rawToken.uppercased() {
        case "ESTABLISHED":
            self = .established
        case "LISTEN":
            self = .listen
        case "CLOSE_WAIT":
            self = .closeWait
        case "TIME_WAIT":
            self = .timeWait
        case "SYN_SENT":
            self = .synSent
        default:
            self = .other
        }
    }

    public var displayTitle: String {
        rawValue
    }

    public var loadLevel: ResourceLoadLevel {
        switch self {
        case .established, .listen, .other:
            .optimal
        case .closeWait, .timeWait, .synSent:
            .elevated
        }
    }
}
