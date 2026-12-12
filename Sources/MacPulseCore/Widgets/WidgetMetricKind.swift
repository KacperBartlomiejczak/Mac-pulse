import Foundation

public enum WidgetMetricKind: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case cpu
    case memory
    case disk
    case network

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .cpu:
            return "CPU"
        case .memory:
            return "RAM"
        case .disk:
            return "Dysk"
        case .network:
            return "Sieć"
        }
    }

    public var subtitle: String {
        switch self {
        case .cpu:
            return "Obciążenie procesora i rdzeni"
        case .memory:
            return "Zużycie pamięci fizycznej i presja"
        case .disk:
            return "Zajętość dysku i transfer odczyt/zapis"
        case .network:
            return "Bieżący transfer pobierania i wysyłania"
        }
    }

    public var systemImage: String {
        switch self {
        case .cpu:
            return "cpu"
        case .memory:
            return "memorychip"
        case .disk:
            return "internaldrive"
        case .network:
            return "network"
        }
    }
}
