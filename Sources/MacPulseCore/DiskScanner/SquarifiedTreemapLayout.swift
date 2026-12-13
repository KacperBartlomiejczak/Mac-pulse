import CoreGraphics
import Foundation

public enum SquarifiedTreemapLayout {
    public static func layout(
        nodes: [DiskTreemapNode],
        in bounds: CGRect,
        padding: CGFloat = 3,
        maxTiles: Int = 40
    ) -> [DiskTreemapTile] {
        guard bounds.width > 1, bounds.height > 1 else { return [] }

        let positiveNodes = nodes
            .filter { $0.sizeBytes > 0 }
            .sorted { lhs, rhs in
                if lhs.sizeBytes != rhs.sizeBytes {
                    return lhs.sizeBytes > rhs.sizeBytes
                }
                return lhs.id < rhs.id
            }

        guard !positiveNodes.isEmpty else { return [] }

        let displayNodes = collapseTailIfNeeded(positiveNodes, maxTiles: max(1, maxTiles))
        let totalBytes = displayNodes.reduce(UInt64(0)) { $0 &+ $1.sizeBytes }
        guard totalBytes > 0 else { return [] }

        let totalArea = Double(bounds.width * bounds.height)
        let items: [(node: DiskTreemapNode, area: Double, share: Double)] = displayNodes.map { node in
            let share = Double(node.sizeBytes) / Double(totalBytes)
            return (node, share * totalArea, share)
        }

        var remainingRect = bounds
        var result: [DiskTreemapTile] = []
        result.reserveCapacity(items.count)

        var index = 0
        while index < items.count {
            guard remainingRect.width > 0.5, remainingRect.height > 0.5 else { break }

            let shortSide = Double(min(remainingRect.width, remainingRect.height))
            var row: [(node: DiskTreemapNode, area: Double, share: Double)] = [items[index]]
            index += 1

            while index < items.count {
                let candidate = items[index]
                let currentWorst = worstAspectRatio(for: row, sideLength: shortSide)
                let nextWorst = worstAspectRatio(for: row + [candidate], sideLength: shortSide)
                if nextWorst <= currentWorst {
                    row.append(candidate)
                    index += 1
                } else {
                    break
                }
            }

            let layoutStep = placeRow(row, in: remainingRect, padding: padding)
            result.append(contentsOf: layoutStep.tiles)
            remainingRect = layoutStep.remaining
        }

        return result
    }

    private static func collapseTailIfNeeded(
        _ sortedNodes: [DiskTreemapNode],
        maxTiles: Int
    ) -> [DiskTreemapNode] {
        guard sortedNodes.count > maxTiles, maxTiles >= 2 else {
            return Array(sortedNodes.prefix(maxTiles))
        }

        let head = Array(sortedNodes.prefix(maxTiles - 1))
        let tail = sortedNodes.dropFirst(maxTiles - 1)
        let tailBytes = tail.reduce(UInt64(0)) { $0 &+ $1.sizeBytes }
        let tailItems = tail.reduce(0) { $0 + $1.itemCount }
        let parentURL = head.first?.url.deletingLastPathComponent() ?? URL(fileURLWithPath: "/")

        let aggregated = DiskTreemapNode(
            id: "\(parentURL.path)::__treemap_tail__",
            url: parentURL,
            name: L10n.text("Pozostałe (\(tail.count))", en: "Other (\(tail.count))"),
            sizeBytes: tailBytes,
            kind: .file,
            category: .other,
            itemCount: tailItems,
            children: [],
            isAggregatedOther: true
        )

        return head + [aggregated]
    }

    private static func worstAspectRatio(
        for row: [(node: DiskTreemapNode, area: Double, share: Double)],
        sideLength: Double
    ) -> Double {
        guard !row.isEmpty, sideLength > 0 else { return .infinity }

        let sum = row.reduce(0.0) { $0 + $1.area }
        guard sum > 0 else { return .infinity }

        let sideSquared = sideLength * sideLength
        let sumSquared = sum * sum
        var worst = 0.0

        for item in row {
            guard item.area > 0 else { continue }
            let ratioA = (sideSquared * item.area) / sumSquared
            let ratioB = sumSquared / (sideSquared * item.area)
            worst = max(worst, max(ratioA, ratioB))
        }

        return worst
    }

    private static func placeRow(
        _ row: [(node: DiskTreemapNode, area: Double, share: Double)],
        in rect: CGRect,
        padding: CGFloat
    ) -> (tiles: [DiskTreemapTile], remaining: CGRect) {
        let rowArea = row.reduce(0.0) { $0 + $1.area }
        guard rowArea > 0 else { return ([], rect) }

        var tiles: [DiskTreemapTile] = []
        tiles.reserveCapacity(row.count)

        let inset = max(0, padding / 2)

        if rect.width >= rect.height {
            let stripWidth = min(rect.width, CGFloat(rowArea / Double(rect.height)))
            var currentY = rect.minY

            for item in row {
                let tileHeight = stripWidth > 0 ? CGFloat(item.area / Double(stripWidth)) : 0
                let clampedHeight = min(tileHeight, rect.maxY - currentY)
                let rawRect = CGRect(x: rect.minX, y: currentY, width: stripWidth, height: max(0, clampedHeight))
                let paddedRect = insetRect(rawRect, by: inset)
                if paddedRect.width > 0.5 && paddedRect.height > 0.5 {
                    tiles.append(DiskTreemapTile(node: item.node, rect: paddedRect, shareOfParent: item.share))
                }
                currentY += clampedHeight
            }

            let remaining = CGRect(
                x: rect.minX + stripWidth,
                y: rect.minY,
                width: max(0, rect.width - stripWidth),
                height: rect.height
            )
            return (tiles, remaining)
        } else {
            let stripHeight = min(rect.height, CGFloat(rowArea / Double(rect.width)))
            var currentX = rect.minX

            for item in row {
                let tileWidth = stripHeight > 0 ? CGFloat(item.area / Double(stripHeight)) : 0
                let clampedWidth = min(tileWidth, rect.maxX - currentX)
                let rawRect = CGRect(x: currentX, y: rect.minY, width: max(0, clampedWidth), height: stripHeight)
                let paddedRect = insetRect(rawRect, by: inset)
                if paddedRect.width > 0.5 && paddedRect.height > 0.5 {
                    tiles.append(DiskTreemapTile(node: item.node, rect: paddedRect, shareOfParent: item.share))
                }
                currentX += clampedWidth
            }

            let remaining = CGRect(
                x: rect.minX,
                y: rect.minY + stripHeight,
                width: rect.width,
                height: max(0, rect.height - stripHeight)
            )
            return (tiles, remaining)
        }
    }

    private static func insetRect(_ rect: CGRect, by inset: CGFloat) -> CGRect {
        let effectiveX = min(inset, rect.width * 0.25)
        let effectiveY = min(inset, rect.height * 0.25)
        return rect.insetBy(dx: effectiveX, dy: effectiveY)
    }
}
