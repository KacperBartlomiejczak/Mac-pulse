import Foundation

public enum DiskScanSortField: String, CaseIterable, Identifiable, Sendable {
    case size
    case name
    case modifiedDate

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .size:
            return "Rozmiar"
        case .name:
            return "Nazwa"
        case .modifiedDate:
            return "Zmodyfikowano"
        }
    }

    public var defaultDirection: ProcessSortDirection {
        switch self {
        case .name:
            return .ascending
        case .size, .modifiedDate:
            return .descending
        }
    }
}
