import Foundation

public enum DiskScanItemKind: String, CaseIterable, Identifiable, Sendable {
    case file
    case folder

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .file:
            return L10n.text("Pliki", en: "Files")
        case .folder:
            return L10n.text("Foldery", en: "Folders")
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
