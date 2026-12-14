import Foundation

public struct StartupItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let label: String
    public let displayName: String
    public let vendorName: String?
    public let category: StartupItemCategory
    public let status: StartupItemStatus
    public let isEnabled: Bool
    public let programPath: String?
    public let programArguments: [String]
    public let plistURL: URL?
    public let appBundleURL: URL?
    public let runAtLoad: Bool
    public let keepAlive: Bool
    public let startInterval: Int?

    public var isManageable: Bool {
        category.isManageableWithoutAdmin && plistURL != nil
    }

    public var primaryPath: String? {
        plistURL?.path ?? appBundleURL?.path ?? programPath
    }

    public var revealURL: URL? {
        plistURL ?? appBundleURL ?? programPath.map { URL(fileURLWithPath: $0) }
    }

    public init(
        id: String,
        label: String,
        displayName: String,
        vendorName: String? = nil,
        category: StartupItemCategory,
        status: StartupItemStatus,
        isEnabled: Bool,
        programPath: String? = nil,
        programArguments: [String] = [],
        plistURL: URL? = nil,
        appBundleURL: URL? = nil,
        runAtLoad: Bool = false,
        keepAlive: Bool = false,
        startInterval: Int? = nil
    ) {
        self.id = id
        self.label = label
        self.displayName = displayName
        self.vendorName = vendorName
        self.category = category
        self.status = status
        self.isEnabled = isEnabled
        self.programPath = programPath
        self.programArguments = programArguments
        self.plistURL = plistURL
        self.appBundleURL = appBundleURL
        self.runAtLoad = runAtLoad
        self.keepAlive = keepAlive
        self.startInterval = startInterval
    }
}
