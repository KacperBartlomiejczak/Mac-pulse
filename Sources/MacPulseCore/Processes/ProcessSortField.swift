import Foundation

public enum ProcessSortField: String, CaseIterable, Identifiable, Sendable {
    case name
    case cpu
    case energy
    case memory
    case disk
    case network

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .name:
            return L10n.text("Aplikacja / Proces", en: "App / Process")
        case .cpu:
            return "CPU"
        case .energy:
            return L10n.text("Energia", en: "Energy")
        case .memory:
            return "RAM"
        case .disk:
            return L10n.text("Dysk I/O", en: "Disk I/O")
        case .network:
            return L10n.text("Sieć (↓ / ↑)", en: "Network (↓ / ↑)")
        }
    }

    public var defaultDirection: ProcessSortDirection {
        switch self {
        case .name:
            return .ascending
        case .cpu, .energy, .memory, .disk, .network:
            return .descending
        }
    }
}
