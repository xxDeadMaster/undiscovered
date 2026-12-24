import MapKit
import SwiftUI

/// The fog and its reveal animation.
///
/// A reveal cuts the new cells out of the permanent fog at once, and covers them with a temporary
/// overlay that fades away. Only that overlay's opacity changes per frame, so nothing is redrawn.
@MainActor
final class FogLayer: NSObject, MapOverlayLayer {
    private struct Reveal {
        let overlay: CellGroupOverlay
        let renderer: CellGroupRenderer
        let start: CFTimeInterval
    }

    let level = MKOverlayLevel.aboveRoads
    var overlays: [any MKOverlay] { [fogOverlay] + reveals.map(\.overlay) }

    /// Number of batches currently fading.
    var activeRevealCount: Int { reveals.count }

    let index: FogCellIndex
    private let geometry: CellGeometryCache
    private let configuration: DiscoveryConfiguration
    private let style: FogStyle
    private let highlight: CGColor

    private let fogOverlay = FogOverlay()
    private let fogRenderer: FogOverlayRenderer
    private weak var mapView: MKMapView?
    private var reveals: [Reveal] = []
    private var displayLink: CADisplayLink?

    init(grid: any GeographicGrid, configuration: DiscoveryConfiguration) {
        self.configuration = configuration
        index = FogCellIndex(maximumDetailLevels: configuration.cache.detailLevelCount)
        geometry = CellGeometryCache(grid: grid, countLimit: configuration.cache.geometryCount)

        let edge = UIColor(configuration.fog.edge)
        let edgeOpacity = configuration.fog.edgeOpacity
        style = FogStyle(
            fog: UIColor(configuration.fog.color).withAlphaComponent(configuration.fog.opacity).cgColor,
            edge: edge.withAlphaComponent(edgeOpacity).cgColor,
            edgeGlow: edge.withAlphaComponent(edgeOpacity * 0.25).cgColor,
            cellLine: edge.withAlphaComponent(edgeOpacity * 0.4).cgColor,
            boundaries: configuration.fog.boundaries,
            minimumHexagonPoints: configuration.limits.minimumHexagonPoints,
            minimumBlockPoints: configuration.limits.minimumBlockPoints
        )
        highlight = edge.withAlphaComponent(0.9).cgColor
        fogRenderer = FogOverlayRenderer(
            overlay: fogOverlay,
            painter: FogPainter(index: index, geometry: geometry, style: style)
        )
        super.init()
    }

    // MARK: MapOverlayLayer

    func didAttach(to mapView: MKMapView) { self.mapView = mapView }

    func renderer(for overlay: any MKOverlay) -> MKOverlayRenderer? {
        if overlay === fogOverlay { return fogRenderer }
        return reveals.first { $0.overlay === overlay }?.renderer
    }

    // MARK: Cells

    /// Replaces everything shown, without animation. Outlines are prepared off the main thread.
    func show(_ cells: [CellID]) async {
        finishReveals()
        let (index, geometry) = (index, geometry)
        await Task.detached(priority: .userInitiated) {
            index.removeAll()
            index.insert(cells, geometry: geometry)
        }.value
        fogRenderer.setNeedsDisplay()
    }

    /// Opens the fog over new cells. Cells that are already open do nothing.
    func reveal(_ cells: [CellID]) async {
        let (index, geometry) = (index, geometry)
        let added = await Task.detached(priority: .userInitiated) {
            index.insert(cells, geometry: geometry)
        }.value
        guard !added.isEmpty else { return }

        let animates = added.count <= configuration.limits.maximumAnimatedCells
            && configuration.fog.revealDuration > 0
            && !UIAccessibility.isReduceMotionEnabled
        if animates { startReveal(of: added) }

        let changed = added.reduce(MKMapRect.null) { $0.union($1.bounds) }
        // Include the edge line around the changed cells.
        fogRenderer.setNeedsDisplay(changed.insetBy(dx: -changed.width * 0.2, dy: -changed.height * 0.2))
    }

    // MARK: Animation

    private func startReveal(of outlines: [CellGeometry]) {
        guard let mapView else { return }
        let overlay = CellGroupOverlay(outlines: outlines)
        let renderer = CellGroupRenderer(overlay: overlay, fill: style.fog, stroke: highlight, lineWidth: 2)
        reveals.append(Reveal(overlay: overlay, renderer: renderer, start: CACurrentMediaTime()))
        mapView.addOverlay(overlay, level: level)

        if displayLink == nil {
            let link = CADisplayLink(target: self, selector: #selector(step))
            link.add(to: .main, forMode: .common)
            displayLink = link
        }
    }

    @objc private func step(_ link: CADisplayLink) {
        let duration = configuration.fog.revealDuration
        for reveal in reveals {
            let progress = min((link.timestamp - reveal.start) / duration, 1)
            // Starts gently, so the first frames cover the moment the permanent fog redraws.
            reveal.renderer.alpha = 1 - progress * progress * (3 - 2 * progress)
        }
        let finished = reveals.filter { link.timestamp - $0.start >= duration }
        guard !finished.isEmpty else { return }
        mapView?.removeOverlays(finished.map(\.overlay))
        reveals.removeAll { reveal in finished.contains { $0.overlay === reveal.overlay } }
        stopLinkIfIdle()
    }

    private func finishReveals() {
        mapView?.removeOverlays(reveals.map(\.overlay))
        reveals = []
        stopLinkIfIdle()
    }

    private func stopLinkIfIdle() {
        guard reveals.isEmpty else { return }
        displayLink?.invalidate()
        displayLink = nil
    }
}
