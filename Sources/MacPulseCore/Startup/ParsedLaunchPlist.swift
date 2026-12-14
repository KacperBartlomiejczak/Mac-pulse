import Foundation

public struct ParsedLaunchPlist: Equatable, Sendable {
    public let label: String
    public let programPath: String?
    public let programArguments: [String]
    public let runAtLoad: Bool
    public let keepAlive: Bool
    public let disabledInPlist: Bool
    public let startInterval: Int?
    public let associatedBundleIdentifiers: [String]

    public init(
        label: String,
        programPath: String?,
        programArguments: [String],
        runAtLoad: Bool,
        keepAlive: Bool,
        disabledInPlist: Bool,
        startInterval: Int?,
        associatedBundleIdentifiers: [String]
    ) {
        self.label = label
        self.programPath = programPath
        self.programArguments = programArguments
        self.runAtLoad = runAtLoad
        self.keepAlive = keepAlive
        self.disabledInPlist = disabledInPlist
        self.startInterval = startInterval
        self.associatedBundleIdentifiers = associatedBundleIdentifiers
    }
}
