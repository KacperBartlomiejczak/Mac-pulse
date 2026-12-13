import Foundation

public enum DiskScanViewMode: String, CaseIterable, Identifiable, Sendable {
    case list
    case treemap

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .list:
            return L10n.text("Lista", en: "List")
        case .treemap:
            return L10n.text("Mapa dysku", en: "Disk Map")
        }
    }

    public var systemImage: String {
        switch self {
        case .list:
            return "list.bullet"
        case .treemap:
            return "square.grid.2x2"
        }
    }
}
