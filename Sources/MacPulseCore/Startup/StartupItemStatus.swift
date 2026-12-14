import SwiftUI

public enum StartupItemStatus: Hashable, Sendable {
    case running(pid: Int32)
    case enabled
    case disabled
    case requiresApproval

    public var label: String {
        switch self {
        case .running(let pid):
            return L10n.text("Działa (PID \(pid))", en: "Running (PID \(pid))")
        case .enabled:
            return L10n.text("Włączony", en: "Enabled")
        case .disabled:
            return L10n.text("Wyłączony", en: "Disabled")
        case .requiresApproval:
            return L10n.text("Wymaga zgody", en: "Needs Approval")
        }
    }

    public var isActive: Bool {
        switch self {
        case .running, .enabled:
            return true
        case .disabled, .requiresApproval:
            return false
        }
    }

    public var color: Color {
        switch self {
        case .running:
            return ThemeColors.statusOptimal
        case .enabled:
            return ThemeColors.statusOptimalCyan
        case .disabled:
            return ThemeColors.textTertiary
        case .requiresApproval:
            return ThemeColors.statusElevated
        }
    }
}
