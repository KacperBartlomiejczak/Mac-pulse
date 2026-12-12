import AppKit
import CoreGraphics
import Foundation

public enum DesktopWidgetPlacementMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case desktop
    case floating

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .desktop:
            return "Na pulpicie"
        case .floating:
            return "Zawsze na wierzchu"
        }
    }

    public var description: String {
        switch self {
        case .desktop:
            return "Przypięte do pulpitu pod normalnymi oknami aplikacji"
        case .floating:
            return "Pływają nad oknami innych aplikacji (HUD)"
        }
    }

    public var windowLevel: NSWindow.Level {
        switch self {
        case .desktop:
            let desktopIconLevel = Int(CGWindowLevelForKey(.desktopIconWindow))
            return NSWindow.Level(rawValue: desktopIconLevel + 1)
        case .floating:
            return .floating
        }
    }
}
