import Foundation

public enum DiskScanSortField: String, CaseIterable, Identifiable, Sendable {
    case size
    case name
    case modifiedDate

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .size:
            return L10n.text("Rozmiar", en: "Size")
        case .name:
            return L10n.text("Nazwa", en: "Name")
        case .modifiedDate:
            return L10n.text("Zmodyfikowano", en: "Modified")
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
