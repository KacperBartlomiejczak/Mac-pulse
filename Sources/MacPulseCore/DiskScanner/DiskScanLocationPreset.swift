import Foundation

public enum DiskScanLocationPreset: String, CaseIterable, Identifiable, Sendable {
    case home
    case downloads
    case desktop
    case documents
    case applications

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .home:
            return L10n.text("Katalog domowy", en: "Home")
        case .downloads:
            return L10n.text("Pobrane", en: "Downloads")
        case .desktop:
            return L10n.text("Biurko", en: "Desktop")
        case .documents:
            return L10n.text("Dokumenty", en: "Documents")
        case .applications:
            return L10n.text("Aplikacje", en: "Applications")
        }
    }

    public var systemImage: String {
        switch self {
        case .home:
            return "house.fill"
        case .downloads:
            return "arrow.down.circle.fill"
        case .desktop:
            return "menubar.dock.rectangle"
        case .documents:
            return "doc.on.doc.fill"
        case .applications:
            return "square.grid.2x2.fill"
        }
    }

    public var url: URL {
        let homeURL = FileManager.default.homeDirectoryForCurrentUser
        switch self {
        case .home:
            return homeURL
        case .downloads:
            return homeURL.appendingPathComponent("Downloads", isDirectory: true)
        case .desktop:
            return homeURL.appendingPathComponent("Desktop", isDirectory: true)
        case .documents:
            return homeURL.appendingPathComponent("Documents", isDirectory: true)
        case .applications:
            return URL(fileURLWithPath: "/Applications", isDirectory: true)
        }
    }
}
