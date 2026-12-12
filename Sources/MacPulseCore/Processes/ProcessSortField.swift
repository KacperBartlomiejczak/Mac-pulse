import Foundation

public enum ProcessSortField: String, CaseIterable, Identifiable, Sendable {
    case name
    case cpu
    case memory
    case disk
    case network

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .name:
            return "Aplikacja / Proces"
        case .cpu:
            return "CPU"
        case .memory:
            return "RAM"
        case .disk:
            return "Dysk I/O"
        case .network:
            return "Sieć (↓ / ↑)"
        }
    }

    public var defaultDirection: ProcessSortDirection {
        switch self {
        case .name:
            return .ascending
        case .cpu, .memory, .disk, .network:
            return .descending
        }
    }
}
