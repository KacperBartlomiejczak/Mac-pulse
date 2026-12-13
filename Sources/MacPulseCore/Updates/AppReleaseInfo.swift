import Foundation

public struct AppReleaseInfo: Sendable, Equatable {
    public let version: SemanticVersion
    public let tagName: String
    public let title: String
    public let releaseNotes: String
    public let htmlURL: URL
    public let dmgAssetName: String?
    public let dmgDownloadURL: URL?
    public let dmgSizeBytes: Int64?
    public let publishedAt: Date?

    public init(
        version: SemanticVersion,
        tagName: String,
        title: String,
        releaseNotes: String,
        htmlURL: URL,
        dmgAssetName: String? = nil,
        dmgDownloadURL: URL? = nil,
        dmgSizeBytes: Int64? = nil,
        publishedAt: Date? = nil
    ) {
        self.version = version
        self.tagName = tagName
        self.title = title
        self.releaseNotes = releaseNotes
        self.htmlURL = htmlURL
        self.dmgAssetName = dmgAssetName
        self.dmgDownloadURL = dmgDownloadURL
        self.dmgSizeBytes = dmgSizeBytes
        self.publishedAt = publishedAt
    }

    public var hasDirectDownload: Bool {
        dmgDownloadURL != nil
    }
}
