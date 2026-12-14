import Foundation

public enum DuplicateFinderTab: String, CaseIterable, Identifiable, Sendable {
    case duplicates
    case staleFiles

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .duplicates: return L10n.text("Duplikaty", en: "Duplicates")
        case .staleFiles: return L10n.text("Stare pliki", en: "Old files")
        }
    }
}
