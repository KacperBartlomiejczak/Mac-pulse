import CoreGraphics
import Foundation

public enum DesktopWidgetStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case compact
    case detailed

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .compact:
            return "Kompaktowy"
        case .detailed:
            return "Szczegółowy"
        }
    }

    public var description: String {
        switch self {
        case .compact:
            return "Mniejszy kafelek z kluczową wartością i paskiem postępu"
        case .detailed:
            return "Rozszerzony kafelek z wykresem historii i detalami"
        }
    }

    public var panelSize: CGSize {
        switch self {
        case .compact:
            return CGSize(width: 224, height: 128)
        case .detailed:
            return CGSize(width: 272, height: 192)
        }
    }
}
