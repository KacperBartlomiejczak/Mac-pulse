import Foundation

public enum MenuBarValueFormat: String, CaseIterable, Identifiable, Codable, Sendable {
    case percentage
    case capacity

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .percentage:
            return "Procenty (%)"
        case .capacity:
            return "Zużyte GB"
        }
    }

    public var description: String {
        switch self {
        case .percentage:
            return "Pokazuje procent zużycia CPU, RAM i Dysku (np. 14%, 69%, 31%)"
        case .capacity:
            return "Pokazuje zużyte GB dla RAM i Dysku (np. 5.5 GB, 70 GB) oraz % dla CPU"
        }
    }
}
