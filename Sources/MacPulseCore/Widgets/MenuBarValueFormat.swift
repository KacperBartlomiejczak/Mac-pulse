import Foundation

public enum MenuBarValueFormat: String, CaseIterable, Identifiable, Codable, Sendable {
    case percentage
    case capacity

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .percentage:
            return L10n.text("Procenty (%)", en: "Percentage (%)")
        case .capacity:
            return L10n.text("Zużyte GB", en: "Used GB")
        }
    }

    public var description: String {
        switch self {
        case .percentage:
            return L10n.text(
                "Pokazuje procent zużycia CPU, RAM i Dysku (np. 14%, 69%, 31%)",
                en: "Displays CPU, RAM, and Disk utilization percentage (e.g. 14%, 69%, 31%)"
            )
        case .capacity:
            return L10n.text(
                "Pokazuje zużyte GB dla RAM i Dysku (np. 5.5 GB, 70 GB) oraz % dla CPU",
                en: "Displays used GB for RAM and Disk (e.g. 5.5 GB, 70 GB) and % for CPU"
            )
        }
    }
}
