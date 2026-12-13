import Foundation

public enum NetworkProtocolKind: String, CaseIterable, Sendable, Equatable {
    case tcp = "TCP"
    case udp = "UDP"
    case other = "OTHER"

    public init(rawToken: String) {
        switch rawToken.uppercased() {
        case "TCP":
            self = .tcp
        case "UDP":
            self = .udp
        default:
            self = .other
        }
    }
}
