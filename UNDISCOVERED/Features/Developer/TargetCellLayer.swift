#if DEVELOPER_TOOLS
import MapKit
import SwiftUI

/// Outlines the cell the developer tools will act on.
@MainActor
final class TargetCellLayer: MapOverlayLayer {
    let level = MKOverlayLevel.aboveLabels
    var overlays: [any MKOverlay] { overlay.map { [$0] } ?? [] }

    private let grid: any GeographicGrid
    private weak var mapView: MKMapView?
    private var overlay: CellGroupOverlay?

    init(grid: any GeographicGrid) { self.grid = grid }

    func didAttach(to mapView: MKMapView) { self.mapView = mapView }

    func renderer(for overlay: any MKOverlay) -> MKOverlayRenderer? {
        guard let own = self.overlay, overlay === own else { return nil }
        return CellGroupRenderer(
            overlay: own, fill: nil, stroke: UIColor(AppColors.warning).cgColor, lineWidth: 2.5
        )
    }

    func show(_ cell: CellID?) {
        if let overlay { mapView?.removeOverlay(overlay) }
        overlay = cell
            .flatMap { CellGeometry(cell: $0, grid: grid) }
            .map { CellGroupOverlay(outlines: [$0]) }
        if let overlay { mapView?.addOverlay(overlay, level: level) }
    }
}
#endif
