import CoreGraphics
import MapKit

/// Colors resolved once on the main thread, then read by MapKit's drawing threads.
struct FogStyle: @unchecked Sendable {
    let fog: CGColor
    let edge: CGColor
    let edgeGlow: CGColor
    let cellLine: CGColor
    let boundaries: DiscoveryConfiguration.BoundaryVisibility
    let minimumHexagonPoints: Double
    let minimumBlockPoints: Double
}

/// Draws fog for one piece of the map. Everything is in map points, so MapKit keeps it aligned
/// through panning, zooming, rotation and pitch.
struct FogPainter: Sendable {
    let index: FogCellIndex
    let geometry: CellGeometryCache
    let style: FogStyle

    /// The context must map one unit to one map point.
    func draw(_ rect: MKMapRect, zoomScale: Double, in context: CGContext) {
        context.saveGState()
        defer { context.restoreGState() }

        // Large coordinates lose precision while drawing, so work relative to this tile.
        context.translateBy(x: rect.minX, y: rect.minY)
        let tile = CGRect(x: 0, y: 0, width: rect.width, height: rect.height)
        context.clip(to: tile)
        context.setBlendMode(.copy)
        context.setFillColor(style.fog)
        context.fill(tile)

        let extent = index.largestCellExtent
        guard extent > 0 else { return }

        // The map repeats at the 180° meridian. Also look one world to each side for cells there.
        let worldWidth = MKMapRect.world.width
        let reach = rect.insetBy(dx: -extent, dy: -extent)
        for shift in [0, -worldWidth, worldWidth] {
            let source = rect.offsetBy(dx: shift, dy: 0)
            guard shift == 0 || reach.minX < 0 || reach.maxX > worldWidth else { continue }
            let cellPoints = extent * zoomScale
            if cellPoints >= style.minimumHexagonPoints {
                clearHexagons(in: source, zoomScale: zoomScale, context: context)
            } else if cellPoints >= style.minimumBlockPoints {
                clear(index.blocks(near: source), origin: source.origin, context: context)
            } else {
                clear(index.dots(in: source, dotSize: 1 / zoomScale), origin: source.origin, context: context)
            }
        }
    }

    private func clear(_ rects: [MKMapRect], origin: MKMapPoint, context: CGContext) {
        guard !rects.isEmpty else { return }
        context.setBlendMode(.clear)
        context.fill(rects.map {
            CGRect(x: $0.minX - origin.x, y: $0.minY - origin.y, width: $0.width, height: $0.height)
        })
    }

    private func clearHexagons(in rect: MKMapRect, zoomScale: Double, context: CGContext) {
        let edges = CGMutablePath()
        var openings: [CGMutablePath] = []
        for (position, nearby) in index.cells(near: rect).enumerated() {
            guard let outline = geometry.geometry(for: nearby.cell) else { continue }
            // Drawing time grows much faster than path size, so keep each path small.
            if position % Self.cellsPerPath == 0 || openings.isEmpty { openings.append(CGMutablePath()) }
            openings.last?.addOutline(outline, origin: rect.origin)
            if nearby.isEdge { edges.addOutline(outline, origin: rect.origin) }
        }
        guard !openings.isEmpty else { return }
        context.setLineJoin(.round)

        // Outline the cells that touch fog, then cut every cell out. That removes the inner half of
        // each line, which leaves a line only where discovered ground meets fog.
        if style.boundaries != .hidden, !edges.isEmpty {
            context.setBlendMode(.normal)
            // Thinner lines on small cells, so the edge never outweighs the opening.
            let weight = min(1, index.largestCellExtent * zoomScale / 24)
            for (color, width) in [(style.edgeGlow, 7.0), (style.edge, 2.5)] {
                context.addPath(edges)
                context.setStrokeColor(color)
                context.setLineWidth(width * weight / zoomScale)
                context.strokePath()
            }
        }

        // The thin extra stroke closes hairline gaps between neighbors.
        context.setBlendMode(.clear)
        context.setLineWidth(0.5 / zoomScale)
        for path in openings {
            context.addPath(path)
            context.drawPath(using: .fillStroke)
        }

        if style.boundaries == .allCells {
            context.setBlendMode(.normal)
            context.setStrokeColor(style.cellLine)
            context.setLineWidth(1 / zoomScale)
            for path in openings {
                context.addPath(path)
                context.strokePath()
            }
        }
    }

    private static let cellsPerPath = 64
}

extension CGMutablePath {
    func addOutline(_ outline: CellGeometry, origin: MKMapPoint) {
        addLines(between: outline.points.map { CGPoint(x: $0.x - origin.x, y: $0.y - origin.y) })
        closeSubpath()
    }
}
