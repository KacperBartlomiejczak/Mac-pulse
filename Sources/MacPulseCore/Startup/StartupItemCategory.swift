import Foundation

public enum StartupItemCategory: String, CaseIterable, Identifiable, Sendable {
    case userLaunchAgent
    case systemLaunchAgent
    case systemLaunchDaemon
    case loginItem

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .userLaunchAgent:
            return L10n.text("Agenty użytkownika", en: "User Agents")
        case .systemLaunchAgent:
            return L10n.text("Agenty systemowe", en: "System Agents")
        case .systemLaunchDaemon:
            return L10n.text("Demony systemowe", en: "System Daemons")
        case .loginItem:
            return L10n.text("Aplikacje logowania", en: "Login Items")
        }
    }

    public var shortBadgeTitle: String {
        switch self {
        case .userLaunchAgent:
            return L10n.text("User Agent", en: "User Agent")
        case .systemLaunchAgent:
            return L10n.text("System Agent", en: "System Agent")
        case .systemLaunchDaemon:
            return L10n.text("Daemon", en: "Daemon")
        case .loginItem:
            return L10n.text("Login Item", en: "Login Item")
        }
    }

    public var systemImage: String {
        switch self {
        case .userLaunchAgent:
            return "person.badge.clock"
        case .systemLaunchAgent:
            return "gearshape.2"
        case .systemLaunchDaemon:
            return "server.rack"
        case .loginItem:
            return "app.badge.checkmark"
        }
    }

    /// Tylko agenty użytkownika (`~/Library/LaunchAgents`) można bezpiecznie przełączać bez hasła administratora.
    public var isManageableWithoutAdmin: Bool {
        self == .userLaunchAgent
    }

    public var locationDescription: String {
        switch self {
        case .userLaunchAgent:
            return "~/Library/LaunchAgents"
        case .systemLaunchAgent:
            return "/Library/LaunchAgents"
        case .systemLaunchDaemon:
            return "/Library/LaunchDaemons"
        case .loginItem:
            return L10n.text("Ustawienia systemowe → Elementy logowania", en: "System Settings → Login Items")
        }
    }
}
