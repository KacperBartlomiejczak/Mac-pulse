import Foundation

public enum DiskScanItemKind: String, CaseIterable, Identifiable, Sendable {
    case file
    case folder

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .file:
            return "Pliki"
        case .folder:
            return "Foldery"
        }
    }

    public var systemImage: String {
        switch self {
        case .file:
            return "doc.fill"
        case .folder:
            return "folder.fill"
        }
    }
}
