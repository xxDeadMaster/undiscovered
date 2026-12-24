import MapKit

/// Covers the whole Earth: everything is undiscovered until a cell is cut out of it.
final class FogOverlay: NSObject, MKOverlay {
    let coordinate = CLLocationCoordinate2D(latitude: 0, longitude: 0)
    let boundingMapRect = MKMapRect.world
}

/// MapKit calls this only for tiles that are on screen, off the main thread, and caches the result.
final class FogOverlayRenderer: MKOverlayRenderer {
    private let painter: FogPainter

    init(overlay: FogOverlay, painter: FogPainter) {
        self.painter = painter
        super.init(overlay: overlay)
    }

    override func draw(_ mapRect: MKMapRect, zoomScale: MKZoomScale, in context: CGContext) {
        // The overlay starts at the map's origin, so drawing units already equal map points.
        painter.draw(mapRect, zoomScale: Double(zoomScale), in: context)
    }
}

/// A short-lived or development-only group of cells drawn above the fog.
final class CellGroupOverlay: NSObject, MKOverlay {
    let outlines: [CellGeometry]
    let boundingMapRect: MKMapRect
    var coordinate: CLLocationCoordinate2D {
        MKMapPoint(x: boundingMapRect.midX, y: boundingMapRect.midY).coordinate
    }

    init(outlines: [CellGeometry]) {
        self.outlines = outlines
        let bounds = outlines.reduce(MKMapRect.null) { $0.union($1.bounds) }
        // Room for the outline's width.
        boundingMapRect = bounds.insetBy(dx: -bounds.width * 0.1, dy: -bounds.height * 0.1)
    }
}

final class CellGroupRenderer: MKOverlayRenderer {
    private let outlines: [CellGeometry]
    private let origin: MKMapPoint
    private let fill: CGColor?
    private let stroke: CGColor
    private let lineWidth: Double

    init(overlay: CellGroupOverlay, fill: CGColor?, stroke: CGColor, lineWidth: Double) {
        outlines = overlay.outlines
        origin = overlay.boundingMapRect.origin
        self.fill = fill
        self.stroke = stroke
        self.lineWidth = lineWidth
        super.init(overlay: overlay)
    }

    override func draw(_ mapRect: MKMapRect, zoomScale: MKZoomScale, in context: CGContext) {
        let path = CGMutablePath()
        for outline in outlines where outline.bounds.intersects(mapRect) {
            path.addOutline(outline, origin: origin)
        }
        guard !path.isEmpty else { return }
        if let fill {
            context.addPath(path)
            context.setFillColor(fill)
            context.fillPath()
        }
        context.addPath(path)
        context.setStrokeColor(stroke)
        context.setLineWidth(lineWidth / Double(zoomScale))
        context.setLineJoin(.round)
        context.strokePath()
    }
}
