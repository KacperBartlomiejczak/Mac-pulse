import Foundation

public enum ThermalStateLevel: String, Sendable, Equatable, CaseIterable {
    case nominal
    case fair
    case serious
    case critical

    public var title: String {
        switch self {
        case .nominal:
            return L10n.text("Optymalna", en: "Nominal")
        case .fair:
            return L10n.text("Lekko ciepła", en: "Fair")
        case .serious:
            return L10n.text("Podwyższona", en: "Elevated")
        case .critical:
            return L10n.text("Krytyczna", en: "Critical")
        }
    }

    public var loadLevel: ResourceLoadLevel {
        switch self {
        case .nominal, .fair:
            return .optimal
        case .serious:
            return .elevated
        case .critical:
            return .critical
        }
    }

    public init(processThermalState: ProcessInfo.ThermalState) {
        switch processThermalState {
        case .nominal:
            self = .nominal
        case .fair:
            self = .fair
        case .serious:
            self = .serious
        case .critical:
            self = .critical
        @unknown default:
            self = .nominal
        }
    }
}
