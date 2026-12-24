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
            if extent * zoomScale < style.minimumHexagonPoints {
                clearDots(in: source, zoomScale: zoomScale, context: context)
            } else {
                clearHexagons(in: source, zoomScale: zoomScale, context: context)
            }
        }
    }

    private func clearDots(in rect: MKMapRect, zoomScale: Double, context: CGContext) {
        let dots = index.dots(in: rect, dotSize: 1 / zoomScale)
        guard !dots.isEmpty else { return }
        context.setBlendMode(.clear)
        context.fill(dots.map {
            CGRect(x: $0.minX - rect.minX, y: $0.minY - rect.minY, width: $0.width, height: $0.height)
        })
    }

    private func clearHexagons(in rect: MKMapRect, zoomScale: Double, context: CGContext) {
        let path = CGMutablePath()
        for cell in index.cells(near: rect) {
            if let outline = geometry.geometry(for: cell) { path.addOutline(outline, origin: rect.origin) }
        }
        guard !path.isEmpty else { return }
        context.setLineJoin(.round)

        // Stroke every outline, then cut every cell out. Lines between neighbors are cut away with
        // them, which leaves a line only where discovered ground meets fog.
        if style.boundaries != .hidden {
            context.setBlendMode(.normal)
            // Thinner lines on small cells, so the edge never outweighs the opening.
            let weight = min(1, index.largestCellExtent * zoomScale / 24)
            for (color, width) in [(style.edgeGlow, 7.0), (style.edge, 2.5)] {
                context.addPath(path)
                context.setStrokeColor(color)
                context.setLineWidth(width * weight / zoomScale)
                context.strokePath()
            }
        }

        // The thin extra stroke closes hairline gaps between neighbors.
        context.setBlendMode(.clear)
        context.addPath(path)
        context.setLineWidth(0.5 / zoomScale)
        context.drawPath(using: .fillStroke)

        if style.boundaries == .allCells {
            context.setBlendMode(.normal)
            context.addPath(path)
            context.setStrokeColor(style.cellLine)
            context.setLineWidth(1 / zoomScale)
            context.strokePath()
        }
    }
}

extension CGMutablePath {
    func addOutline(_ outline: CellGeometry, origin: MKMapPoint) {
        addLines(between: outline.points.map { CGPoint(x: $0.x - origin.x, y: $0.y - origin.y) })
        closeSubpath()
    }
}
