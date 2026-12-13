import Foundation
import UniformTypeIdentifiers

public enum DiskFileCategory: String, CaseIterable, Identifiable, Sendable {
    case all
    case video
    case image
    case archive
    case diskImage
    case document
    case audio
    case other

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .all:
            return L10n.text("Wszystkie", en: "All")
        case .video:
            return L10n.text("Wideo", en: "Video")
        case .image:
            return L10n.text("Obrazy", en: "Images")
        case .archive:
            return L10n.text("Archiwa", en: "Archives")
        case .diskImage:
            return "DMG / App"
        case .document:
            return L10n.text("Dokumenty", en: "Documents")
        case .audio:
            return "Audio"
        case .other:
            return L10n.text("Inne", en: "Other")
        }
    }

    public var systemImage: String {
        switch self {
        case .all:
            return "square.grid.2x2"
        case .video:
            return "film"
        case .image:
            return "photo"
        case .archive:
            return "archivebox"
        case .diskImage:
            return "opticaldiscdrive"
        case .document:
            return "doc.text"
        case .audio:
            return "waveform"
        case .other:
            return "doc"
        }
    }

    public static func classify(url: URL) -> DiskFileCategory {
        classify(fileExtension: url.pathExtension)
    }

    public static func classify(fileExtension: String) -> DiskFileCategory {
        let ext = fileExtension.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !ext.isEmpty else { return .other }

        if diskImageExtensions.contains(ext) {
            return .diskImage
        }
        if archiveExtensions.contains(ext) {
            return .archive
        }
        if videoExtensions.contains(ext) {
            return .video
        }
        if audioExtensions.contains(ext) {
            return .audio
        }
        if imageExtensions.contains(ext) {
            return .image
        }
        if documentExtensions.contains(ext) {
            return .document
        }

        if let type = UTType(filenameExtension: ext) {
            if type.conforms(to: .movie) || type.conforms(to: .video) {
                return .video
            }
            if type.conforms(to: .audio) {
                return .audio
            }
            if type.conforms(to: .image) {
                return .image
            }
            if type.conforms(to: .archive) {
                return .archive
            }
            if type.conforms(to: .diskImage) || type.conforms(to: .applicationBundle) {
                return .diskImage
            }
            if type.conforms(to: .pdf)
                || type.conforms(to: .presentation)
                || type.conforms(to: .spreadsheet)
                || type.conforms(to: .text)
            {
                return .document
            }
        }

        return .other
    }

    private static let videoExtensions: Set<String> = [
        "mp4", "mov", "mkv", "avi", "webm", "m4v", "wmv", "flv", "ts", "prores"
    ]

    private static let audioExtensions: Set<String> = [
        "mp3", "wav", "flac", "aac", "m4a", "ogg", "aiff", "alac", "opus"
    ]

    private static let imageExtensions: Set<String> = [
        "png", "jpg", "jpeg", "heic", "heif", "webp", "gif", "tiff", "tif", "raw", "dng", "cr2", "nef", "psd", "svg"
    ]

    private static let archiveExtensions: Set<String> = [
        "zip", "tar", "gz", "tgz", "bz2", "xz", "7z", "rar", "zst", "lz4", "xcarchive"
    ]

    private static let diskImageExtensions: Set<String> = [
        "dmg", "iso", "pkg", "app", "img", "sparseimage", "sparsebundle", "vmdk", "qcow2", "ova"
    ]

    private static let documentExtensions: Set<String> = [
        "pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "pages", "numbers", "key", "txt", "md", "rtf", "csv", "epub"
    ]
}
