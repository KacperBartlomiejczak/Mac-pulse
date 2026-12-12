import Foundation

public enum ProcessTerminationMode: String, Sendable, Equatable {
    case graceful
    case force

    public var title: String {
        switch self {
        case .graceful:
            return "Zakończ proces"
        case .force:
            return "Wymuś zakończenie"
        }
    }
}
