import Foundation

public enum NetworkConnectionFilter: String, CaseIterable, Identifiable, Sendable {
    case all
    case established
    case listening

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .all:
            L10n.text("Wszystkie", en: "All")
        case .established:
            L10n.text("Aktywne", en: "Established")
        case .listening:
            L10n.text("Nasłuchujące", en: "Listening")
        }
    }
}
