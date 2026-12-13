import AppKit
import Foundation

public enum MenuBarTextPosition: String, CaseIterable, Identifiable, Codable, Sendable {
    case leading
    case trailing

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .leading:
            return L10n.text("Po lewej od ikony", en: "Left of Icon")
        case .trailing:
            return L10n.text("Po prawej od ikony", en: "Right of Icon")
        }
    }

    public var description: String {
        switch self {
        case .leading:
            return L10n.text(
                "Wartość wyświetlana po lewej stronie ikony (np. 14% ◉)",
                en: "Value shown on the left side of the icon (e.g. 14% ◉)"
            )
        case .trailing:
            return L10n.text(
                "Wartość wyświetlana po prawej stronie ikony (np. ◉ 14%)",
                en: "Value shown on the right side of the icon (e.g. ◉ 14%)"
            )
        }
    }

    public var buttonImagePosition: NSControl.ImagePosition {
        switch self {
        case .leading:
            return .imageTrailing
        case .trailing:
            return .imageLeading
        }
    }
}
