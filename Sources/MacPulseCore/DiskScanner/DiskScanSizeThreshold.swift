import Foundation

public enum DiskScanSizeThreshold: UInt64, CaseIterable, Identifiable, Sendable {
    case tenMB = 10_485_760
    case fiftyMB = 52_428_800
    case hundredMB = 104_857_600
    case fiveHundredMB = 524_288_000
    case oneGB = 1_073_741_824

    public var id: UInt64 { rawValue }

    public var title: String {
        switch self {
        case .tenMB:
            return "≥ 10 MB"
        case .fiftyMB:
            return "≥ 50 MB"
        case .hundredMB:
            return "≥ 100 MB"
        case .fiveHundredMB:
            return "≥ 500 MB"
        case .oneGB:
            return "≥ 1 GB"
        }
    }
}
