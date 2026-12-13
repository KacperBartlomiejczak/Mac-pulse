import Foundation

public struct ProcessNetworkSample: Sendable, Equatable {
    public let pid: pid_t
    public let appName: String
    public let appPath: String?
    public let bytesIn: UInt64
    public let bytesOut: UInt64

    public init(
        pid: pid_t,
        appName: String,
        appPath: String? = nil,
        bytesIn: UInt64,
        bytesOut: UInt64
    ) {
        self.pid = pid
        self.appName = appName
        self.appPath = appPath
        self.bytesIn = bytesIn
        self.bytesOut = bytesOut
    }
}

public struct AppNetworkUsageRecord: Codable, Sendable, Equatable, Identifiable {
    public var id: String { appName }

    public let appName: String
    public var appPath: String?
    public var bytesIn: UInt64
    public var bytesOut: UInt64

    public init(
        appName: String,
        appPath: String? = nil,
        bytesIn: UInt64 = 0,
        bytesOut: UInt64 = 0
    ) {
        self.appName = appName
        self.appPath = appPath
        self.bytesIn = bytesIn
        self.bytesOut = bytesOut
    }

    public var totalBytes: UInt64 {
        bytesIn &+ bytesOut
    }
}

public struct DailyNetworkUsageBucket: Codable, Sendable, Equatable {
    /// Day key formatted as `yyyy-MM-dd` in local calendar.
    public let dayKey: String
    public var apps: [String: AppNetworkUsageRecord]

    public init(dayKey: String, apps: [String: AppNetworkUsageRecord] = [:]) {
        self.dayKey = dayKey
        self.apps = apps
    }

    public var totalBytesIn: UInt64 {
        apps.values.reduce(0) { $0 &+ $1.bytesIn }
    }

    public var totalBytesOut: UInt64 {
        apps.values.reduce(0) { $0 &+ $1.bytesOut }
    }

    public var totalBytes: UInt64 {
        totalBytesIn &+ totalBytesOut
    }
}

public struct NetworkUsageSummary: Sendable, Equatable {
    public let period: NetworkUsagePeriod
    public let totalBytesIn: UInt64
    public let totalBytesOut: UInt64
    public let apps: [AppNetworkUsageRecord]
    public let activeDaysCount: Int

    public init(
        period: NetworkUsagePeriod,
        totalBytesIn: UInt64,
        totalBytesOut: UInt64,
        apps: [AppNetworkUsageRecord],
        activeDaysCount: Int
    ) {
        self.period = period
        self.totalBytesIn = totalBytesIn
        self.totalBytesOut = totalBytesOut
        self.apps = apps
        self.activeDaysCount = activeDaysCount
    }

    public var totalBytes: UInt64 {
        totalBytesIn &+ totalBytesOut
    }

    public static func empty(for period: NetworkUsagePeriod) -> NetworkUsageSummary {
        NetworkUsageSummary(
            period: period,
            totalBytesIn: 0,
            totalBytesOut: 0,
            apps: [],
            activeDaysCount: 0
        )
    }
}
