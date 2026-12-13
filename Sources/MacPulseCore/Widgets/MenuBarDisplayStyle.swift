import Foundation

public enum MenuBarDisplayStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case compactText
    case sparkline

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .compactText:
            L10n.text("Ikona + wartość", en: "Icon + Value")
        case .sparkline:
            L10n.text("Mikro-wykres (Sparkline)", en: "Micro Sparkline")
        }
    }

    public var description: String {
        switch self {
        case .compactText:
            L10n.text("Kompaktowa ikona systemowa i licznik", en: "Compact system icon and live counter")
        case .sparkline:
            L10n.text("Wykres historii na żywo obok wartości", en: "Live history micro-chart next to value")
        }
    }

    public var systemImage: String {
        switch self {
        case .compactText:
            "gauge.with.dots.needle.33percent"
        case .sparkline:
            "chart.xyaxis.line"
        }
    }
}
