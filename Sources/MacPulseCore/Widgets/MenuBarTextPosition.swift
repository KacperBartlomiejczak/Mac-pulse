import AppKit
import Foundation

public enum MenuBarTextPosition: String, CaseIterable, Identifiable, Codable, Sendable {
    case leading
    case trailing

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .leading:
            return "Po lewej od ikony"
        case .trailing:
            return "Po prawej od ikony"
        }
    }

    public var description: String {
        switch self {
        case .leading:
            return "Wartość wyświetlana po lewej stronie ikony (np. 14% ◉)"
        case .trailing:
            return "Wartość wyświetlana po prawej stronie ikony (np. ◉ 14%)"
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
