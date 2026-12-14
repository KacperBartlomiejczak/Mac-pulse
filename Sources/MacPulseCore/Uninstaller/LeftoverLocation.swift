import Foundation

public enum LeftoverLocation: String, CaseIterable, Identifiable, Sendable {
    case applicationSupport
    case caches
    case preferences
    case containers
    case groupContainers
    case logs
    case savedState
    case launchAgents
    case httpStorages
    case webKit

    public var id: String { rawValue }

    /// Ścieżka względem katalogu domowego użytkownika.
    public var relativePath: String {
        switch self {
        case .applicationSupport: "Library/Application Support"
        case .caches: "Library/Caches"
        case .preferences: "Library/Preferences"
        case .containers: "Library/Containers"
        case .groupContainers: "Library/Group Containers"
        case .logs: "Library/Logs"
        case .savedState: "Library/Saved Application State"
        case .launchAgents: "Library/LaunchAgents"
        case .httpStorages: "Library/HTTPStorages"
        case .webKit: "Library/WebKit"
        }
    }

    /// Dopasowanie po dokładnej nazwie aplikacji dozwolone tylko tam, gdzie programy zakładają foldery "Nazwa".
    public var allowsExactNameMatch: Bool {
        switch self {
        case .applicationSupport, .caches, .logs: true
        default: false
        }
    }

    public var title: String {
        switch self {
        case .applicationSupport: L10n.text("Application Support", en: "Application Support")
        case .caches: L10n.text("Pamięć podręczna", en: "Caches")
        case .preferences: L10n.text("Preferencje", en: "Preferences")
        case .containers: L10n.text("Kontenery", en: "Containers")
        case .groupContainers: L10n.text("Kontenery grupowe", en: "Group Containers")
        case .logs: L10n.text("Logi", en: "Logs")
        case .savedState: L10n.text("Zapisany stan", en: "Saved State")
        case .launchAgents: L10n.text("Agenty autostartu", en: "Launch Agents")
        case .httpStorages: L10n.text("Dane HTTP", en: "HTTP Storage")
        case .webKit: L10n.text("Dane WebKit", en: "WebKit Data")
        }
    }

    public var systemImage: String {
        switch self {
        case .applicationSupport: "folder"
        case .caches: "internaldrive"
        case .preferences: "slider.horizontal.3"
        case .containers, .groupContainers: "shippingbox"
        case .logs: "doc.text"
        case .savedState: "rectangle.on.rectangle"
        case .launchAgents: "power.circle"
        case .httpStorages, .webKit: "globe"
        }
    }
}
