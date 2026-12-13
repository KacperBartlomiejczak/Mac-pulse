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
            return L10n.text("Dysk", en: "Disk")
        case .network:
            return L10n.text("Sieć", en: "Network")
        }
    }

    public var subtitle: String {
        switch self {
        case .cpu:
            return L10n.text("Obciążenie procesora i rdzeni", en: "Processor and core utilization")
        case .memory:
            return L10n.text("Zużycie pamięci fizycznej i presja", en: "Physical memory usage and pressure")
        case .disk:
            return L10n.text("Zajętość dysku i transfer odczyt/zapis", en: "Disk space and read/write throughput")
        case .network:
            return L10n.text("Bieżący transfer pobierania i wysyłania", en: "Live download and upload throughput")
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
