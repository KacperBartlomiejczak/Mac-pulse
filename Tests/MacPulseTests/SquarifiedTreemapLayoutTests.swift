import CoreGraphics
import Foundation
import MacPulseCore
import Testing

@Suite("SquarifiedTreemapLayout & DiskTreemapNode")
struct SquarifiedTreemapLayoutTests {
    private func makeNode(name: String, size: UInt64, kind: DiskScanItemKind = .file) -> DiskTreemapNode {
        DiskTreemapNode(
            url: URL(fileURLWithPath: "/Users/test/\(name)", isDirectory: kind == .folder),
            sizeBytes: size,
            kind: kind
        )
    }

    @Test("Returns empty tiles for empty input or degenerate bounds")
    func handlesEmptyAndDegenerateBounds() {
        let node = makeNode(name: "video.mp4", size: 1_000)

        #expect(SquarifiedTreemapLayout.layout(nodes: [], in: CGRect(x: 0, y: 0, width: 400, height: 300)).isEmpty)
        #expect(SquarifiedTreemapLayout.layout(nodes: [node], in: .zero).isEmpty)
        #expect(SquarifiedTreemapLayout.layout(nodes: [makeNode(name: "empty.txt", size: 0)], in: CGRect(x: 0, y: 0, width: 400, height: 300)).isEmpty)
    }

    @Test("Produces proportional, non-overlapping tiles contained within bounds")
    func laysOutTilesProportionallyWithinBounds() throws {
        let bounds = CGRect(x: 0, y: 0, width: 600, height: 400)
        let nodes = [
            makeNode(name: "a.mp4", size: 600),
            makeNode(name: "b.zip", size: 300),
            makeNode(name: "c.png", size: 100)
        ]

        let tiles = SquarifiedTreemapLayout.layout(nodes: nodes, in: bounds, padding: 0)
        #expect(tiles.count == 3)

        let totalArea = bounds.width * bounds.height
        let tileA = try #require(tiles.first { $0.node.name == "a.mp4" })
        let tileB = try #require(tiles.first { $0.node.name == "b.zip" })
        let tileC = try #require(tiles.first { $0.node.name == "c.png" })

        #expect(abs(tileA.shareOfParent - 0.6) < 0.001)
        #expect(abs(tileB.shareOfParent - 0.3) < 0.001)
        #expect(abs(tileC.shareOfParent - 0.1) < 0.001)

        #expect(abs((tileA.rect.width * tileA.rect.height) - (totalArea * 0.6)) < 1.0)
        #expect(abs((tileB.rect.width * tileB.rect.height) - (totalArea * 0.3)) < 1.0)
        #expect(abs((tileC.rect.width * tileC.rect.height) - (totalArea * 0.1)) < 1.0)

        for tile in tiles {
            #expect(bounds.insetBy(dx: -0.5, dy: -0.5).contains(tile.rect))
        }

        // Verify no two tiles overlap
        for i in 0..<tiles.count {
            for j in (i + 1)..<tiles.count {
                let intersection = tiles[i].rect.intersection(tiles[j].rect)
                let overlapArea = intersection.isNull ? 0 : intersection.width * intersection.height
                #expect(overlapArea < 0.5)
            }
        }
    }

    @Test("Collapses tail items beyond maxTiles into an aggregated node preserving total bytes")
    func collapsesTailBeyondMaxTiles() throws {
        let nodes = (1...10).map { index in
            makeNode(name: "file-\(index).bin", size: UInt64(index * 100))
        }
        let expectedTotalBytes = nodes.reduce(UInt64(0)) { $0 &+ $1.sizeBytes }

        let tiles = SquarifiedTreemapLayout.layout(
            nodes: nodes,
            in: CGRect(x: 0, y: 0, width: 500, height: 400),
            padding: 2,
            maxTiles: 4
        )

        #expect(tiles.count == 4)
        let aggregated = try #require(tiles.first { $0.node.isAggregatedOther })
        #expect(aggregated.node.itemCount == 7)

        let laidOutTotalBytes = tiles.reduce(UInt64(0)) { $0 &+ $1.node.sizeBytes }
        #expect(laidOutTotalBytes == expectedTotalBytes)
    }

    @Test("Removing a nested file updates ancestor sizes and item counts")
    func removesNestedNodeAndRecalculatesSizes() throws {
        let fileA = DiskTreemapNode(
            url: URL(fileURLWithPath: "/Users/test/Media/movie.mp4"),
            sizeBytes: 2_000,
            kind: .file,
            category: .video
        )
        let fileB = DiskTreemapNode(
            url: URL(fileURLWithPath: "/Users/test/Media/clip.mp4"),
            sizeBytes: 500,
            kind: .file,
            category: .video
        )
        let mediaFolder = DiskTreemapNode(
            url: URL(fileURLWithPath: "/Users/test/Media", isDirectory: true),
            sizeBytes: 2_500,
            kind: .folder,
            itemCount: 2,
            children: [fileA, fileB]
        )
        let root = DiskTreemapNode(
            url: URL(fileURLWithPath: "/Users/test", isDirectory: true),
            sizeBytes: 2_500,
            kind: .folder,
            itemCount: 2,
            children: [mediaFolder]
        )

        let updatedRoot = try #require(root.removing(path: fileA.path))
        #expect(updatedRoot.sizeBytes == 500)
        #expect(updatedRoot.itemCount == 1)

        let updatedMedia = try #require(updatedRoot.children.first)
        #expect(updatedMedia.sizeBytes == 500)
        #expect(updatedMedia.children.map(\.name) == ["clip.mp4"])
    }
}
