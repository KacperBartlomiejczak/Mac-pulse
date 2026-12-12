import Foundation

public enum ProcessSortDirection: String, Sendable, Equatable {
    case ascending
    case descending

    public var toggled: ProcessSortDirection {
        switch self {
        case .ascending:
            return .descending
        case .descending:
            return .ascending
        }
    }
}
