import MapKit

/// Finds the discovered cells inside a map rectangle without scanning all of them.
///
/// Close up, cells are grouped into fixed squares. Zoomed out, where a cell is only a point or two,
/// neighboring cells merge into dots, so the work depends on what is visible and not on history size.
///
/// MapKit draws tiles on several threads at once, so every access is locked.
final class FogCellIndex: @unchecked Sendable {
    private struct Square: Hashable {
        let x: Int32
        let y: Int32

        init(_ point: MKMapPoint, size: Double) {
            x = Int32((point.x / size).rounded(.down))
            y = Int32((point.y / size).rounded(.down))
        }

        init(x: Int32, y: Int32) {
            self.x = x
            self.y = y
        }
    }

    private struct Item {
        let cell: CellID
        let center: MKMapPoint
        let extent: Double
    }

    struct NearbyCell: Equatable {
        let cell: CellID
        /// True when at least one neighbor is still fogged.
        let isEdge: Bool
    }

    /// One zoom level's dots, grouped into chunks the size of a map tile.
    private struct DetailLevel {
        let dotSize: Double
        var chunks: [Square: Set<Square>] = [:]
        var lastUse = 0

        static let dotsPerChunk = 256.0

        mutating func insert(_ point: MKMapPoint) {
            chunks[Square(point, size: dotSize * Self.dotsPerChunk), default: []]
                .insert(Square(point, size: dotSize))
        }
    }

    /// About 2.5 km at the equator.
    private static let squareSize = 16_384.0

    private let lock = NSLock()
    private let maximumDetailLevels: Int
    /// Every indexed cell, with how many of its neighbors are still fogged.
    private var foggedNeighbors: [CellID: Int] = [:]
    private var squares: [Square: [Item]] = [:]
    private var levels: [Int: DetailLevel] = [:]
    private var useCounter = 0
    private var largestExtent = 0.0

    init(maximumDetailLevels: Int) {
        self.maximumDetailLevels = max(1, maximumDetailLevels)
    }

    var count: Int { lock.withLock { foggedNeighbors.count } }

    /// Width of the largest indexed cell, in map points.
    var largestCellExtent: Double { lock.withLock { largestExtent } }

    /// Returns the outlines that were added. Cells already present are skipped.
    @discardableResult
    func insert(_ cells: [CellID], geometry cache: CellGeometryCache) -> [CellGeometry] {
        let outlines = cells.compactMap(cache.geometry)
        return lock.withLock {
            outlines.filter { outline in
                guard foggedNeighbors[outline.cell] == nil else { return false }
                var fogged = outline.neighbors.count
                for neighbor in outline.neighbors where foggedNeighbors[neighbor] != nil {
                    foggedNeighbors[neighbor]? -= 1
                    fogged -= 1
                }
                foggedNeighbors[outline.cell] = fogged

                let extent = max(outline.bounds.width, outline.bounds.height)
                let center = MKMapPoint(x: outline.bounds.midX, y: outline.bounds.midY)
                squares[Square(center, size: Self.squareSize), default: []]
                    .append(Item(cell: outline.cell, center: center, extent: extent))
                for level in levels.keys { levels[level]?.insert(center) }
                largestExtent = max(largestExtent, extent)
                return true
            }
        }
    }

    func removeAll() {
        lock.withLock {
            foggedNeighbors = [:]
            squares = [:]
            levels = [:]
            largestExtent = 0
        }
    }

    /// Cells that may touch the rectangle.
    func cells(near rect: MKMapRect) -> [NearbyCell] {
        lock.withLock {
            items(near: rect).map { NearbyCell(cell: $0.cell, isEdge: foggedNeighbors[$0.cell] != 0) }
        }
    }

    /// One square per cell, wide enough to meet its neighbors. Far cheaper to draw than hexagons,
    /// and indistinguishable when a cell is only a few points wide.
    func blocks(near rect: MKMapRect) -> [MKMapRect] {
        lock.withLock {
            items(near: rect).map { item in
                MKMapRect(
                    x: item.center.x - item.extent / 2, y: item.center.y - item.extent / 2,
                    width: item.extent, height: item.extent
                )
            }
        }
    }

    /// Merged dots covering discovered cells. Dots are at least as wide as a cell, so discovered
    /// ground has no gaps. `dotSize` is rounded up to a power of two.
    func dots(in rect: MKMapRect, dotSize: Double) -> [MKMapRect] {
        lock.withLock {
            let exponent = Int(log2(max(dotSize, largestExtent, 1)).rounded(.up))
            let level = detailLevel(exponent)
            let size = level.dotSize
            return items(in: level.chunks, squareSize: size * DetailLevel.dotsPerChunk, area: rect)
                .flatMap { $0 }
                .map { MKMapRect(x: Double($0.x) * size, y: Double($0.y) * size, width: size, height: size) }
                .filter { $0.intersects(rect) }
        }
    }

    private func items(near rect: MKMapRect) -> [Item] {
        let area = rect.insetBy(dx: -largestExtent, dy: -largestExtent)
        return items(in: squares, squareSize: Self.squareSize, area: area)
            .flatMap { $0 }
            .filter { area.contains($0.center) }
    }

    private func detailLevel(_ exponent: Int) -> DetailLevel {
        useCounter += 1
        if levels[exponent] == nil {
            if levels.count >= maximumDetailLevels,
               let oldest = levels.min(by: { $0.value.lastUse < $1.value.lastUse })?.key {
                levels[oldest] = nil
            }
            var level = DetailLevel(dotSize: pow(2, Double(exponent)))
            for item in squares.values.joined() { level.insert(item.center) }
            levels[exponent] = level
        }
        levels[exponent]?.lastUse = useCounter
        return levels[exponent] ?? DetailLevel(dotSize: pow(2, Double(exponent)))
    }

    private func items<Value>(in squares: [Square: Value], squareSize: Double, area: MKMapRect) -> [Value] {
        let first = Square(MKMapPoint(x: area.minX, y: area.minY), size: squareSize)
        let last = Square(MKMapPoint(x: area.maxX, y: area.maxY), size: squareSize)
        let candidates = (Int(last.x) - Int(first.x) + 1) * (Int(last.y) - Int(first.y) + 1)

        // For a wide area, walking the occupied squares is cheaper than probing every position.
        if candidates > squares.count {
            return squares.compactMap { square, value in
                (first.x...last.x).contains(square.x) && (first.y...last.y).contains(square.y) ? value : nil
            }
        }
        return (first.x...last.x).flatMap { x in
            (first.y...last.y).compactMap { y in squares[Square(x: x, y: y)] }
        }
    }
}
