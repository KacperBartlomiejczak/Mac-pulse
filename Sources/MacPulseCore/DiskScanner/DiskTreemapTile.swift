import CoreGraphics
import Foundation

public struct DiskTreemapTile: Identifiable, Hashable, Sendable {
    public let id: String
    public let node: DiskTreemapNode
    public let rect: CGRect
    public let shareOfParent: Double

    public init(
        node: DiskTreemapNode,
        rect: CGRect,
        shareOfParent: Double
    ) {
        self.id = node.id
        self.node = node
        self.rect = rect
        self.shareOfParent = shareOfParent
    }
}
