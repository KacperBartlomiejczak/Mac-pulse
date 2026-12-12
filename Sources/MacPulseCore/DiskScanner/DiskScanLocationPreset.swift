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
            return "Katalog domowy"
        case .downloads:
            return "Pobrane"
        case .desktop:
            return "Biurko"
        case .documents:
            return "Dokumenty"
        case .applications:
            return "Aplikacje"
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
