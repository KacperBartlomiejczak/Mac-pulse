import Foundation

public struct NotchAlert: Identifiable, Sendable, Equatable {
    public var id: String { kind.rawValue }
    public let kind: NotchAlertKind
    public let title: String
    public let detail: String
    public let triggeredAt: Date

    public init(
        kind: NotchAlertKind,
        title: String? = nil,
        detail: String,
        triggeredAt: Date = Date()
    ) {
        self.kind = kind
        self.title = title ?? kind.title
        self.detail = detail
        self.triggeredAt = triggeredAt
    }

    public var severity: ResourceLoadLevel {
        kind.severity
    }

    public var systemImage: String {
        kind.systemImage
    }
}
