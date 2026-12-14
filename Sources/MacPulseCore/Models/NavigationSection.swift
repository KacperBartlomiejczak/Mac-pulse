import Foundation

public enum NavigationSection: String, CaseIterable, Identifiable, Sendable {
    case dashboard
    case processes
    case timeline
    case network
    case diskScanner
    case duplicates
    case junkCleaner
    case startup
    case uninstaller
    case settings

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .dashboard:
            return L10n.text("Dashboard", en: "Dashboard")
        case .processes:
            return L10n.text("Procesy", en: "Processes")
        case .timeline:
            return L10n.text("Oś czasu", en: "Timeline")
        case .network:
            return L10n.text("Sieć", en: "Network")
        case .diskScanner:
            return L10n.text("Skaner dysku", en: "Disk Scanner")
        case .duplicates:
            return L10n.text("Duplikaty", en: "Duplicates")
        case .junkCleaner:
            return L10n.text("Czyszczenie", en: "Cleaner")
        case .startup:
            return L10n.text("Autostart", en: "Startup")
        case .uninstaller:
            return L10n.text("Dezinstalator", en: "Uninstaller")
        case .settings:
            return L10n.text("Ustawienia", en: "Settings")
        }
    }

    public var systemImage: String {
        switch self {
        case .dashboard:
            return "gauge.with.dots.needle.67percent"
        case .processes:
            return "cpu"
        case .timeline:
            return "clock.arrow.trianglehead.counterclockwise.rotate.90"
        case .network:
            return "network"
        case .diskScanner:
            return "internaldrive"
        case .duplicates:
            return "doc.on.doc"
        case .junkCleaner:
            return "sparkles"
        case .startup:
            return "power.circle"
        case .uninstaller:
            return "trash.square"
        case .settings:
            return "gearshape"
        }
    }

    public var subtitle: String {
        switch self {
        case .dashboard:
            return L10n.text("CPU, RAM, Dysk i Sieć w czasie rzeczywistym", en: "Real-time CPU, RAM, Disk, and Network")
        case .processes:
            return L10n.text("Zużycie zasobów per aplikacja i proces", en: "Resource usage per app and process")
        case .timeline:
            return L10n.text("Historia 1h / 24h i winowajcy skoków", en: "1h / 24h history and resource spike culprits")
        case .network:
            return L10n.text("Aktywne połączenia procesów i status Wi-Fi", en: "Active per-process connections and Wi-Fi status")
        case .diskScanner:
            return L10n.text("Wyszukiwanie dużych plików i folderów", en: "Find large files and folders")
        case .duplicates:
            return L10n.text("Identyczne kopie i dawno nieotwierane pliki", en: "Identical copies and long-unopened files")
        case .junkCleaner:
            return L10n.text("Bezpieczne czyszczenie cache, logów i śmieci", en: "Safe cache, logs, and junk cleanup")
        case .startup:
            return L10n.text("Zarządzanie aplikacjami i agentami przy starcie", en: "Manage Login Items and LaunchAgents")
        case .uninstaller:
            return L10n.text("Usuwanie aplikacji wraz z resztkami", en: "Remove apps with their leftovers")
        case .settings:
            return L10n.text("Widgety pulpitu i konfiguracja Menu Bar", en: "Desktop widgets and Menu Bar settings")
        }
    }
}
