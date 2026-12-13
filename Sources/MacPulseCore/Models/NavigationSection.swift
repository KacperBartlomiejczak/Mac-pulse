import Foundation

public enum NavigationSection: String, CaseIterable, Identifiable, Sendable {
    case dashboard
    case processes
    case diskScanner
    case junkCleaner
    case settings

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .dashboard:
            return "Dashboard"
        case .processes:
            return "Procesy"
        case .diskScanner:
            return "Skaner dysku"
        case .junkCleaner:
            return "Czyszczenie"
        case .settings:
            return "Ustawienia"
        }
    }

    public var systemImage: String {
        switch self {
        case .dashboard:
            return "gauge.with.dots.needle.67percent"
        case .processes:
            return "cpu"
        case .diskScanner:
            return "internaldrive"
        case .junkCleaner:
            return "sparkles"
        case .settings:
            return "gearshape"
        }
    }

    public var subtitle: String {
        switch self {
        case .dashboard:
            return "CPU, RAM, Dysk i Sieć w czasie rzeczywistym"
        case .processes:
            return "Zużycie zasobów per aplikacja i proces"
        case .diskScanner:
            return "Wyszukiwanie dużych plików i folderów"
        case .junkCleaner:
            return "Bezpieczne czyszczenie cache, logów i śmieci"
        case .settings:
            return "Widgety pulpitu i konfiguracja Menu Bar"
        }
    }
}
