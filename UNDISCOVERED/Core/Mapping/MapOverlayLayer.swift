import MapKit

/// Something drawn on the map. `MapCoordinator` hosts layers without knowing what they show.
@MainActor
protocol MapOverlayLayer: AnyObject {
    var overlays: [any MKOverlay] { get }
    var level: MKOverlayLevel { get }

    /// Gives the layer the map, for overlays it adds and removes itself.
    func didAttach(to mapView: MKMapView)

    /// Returns nil for overlays that belong to another layer.
    func renderer(for overlay: any MKOverlay) -> MKOverlayRenderer?
}
