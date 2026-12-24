import MapKit

/// Phase 2 seam. The fog renderer conforms to this and is handed to `MapCoordinator.attach(_:)`.
/// The Explore screen does not change.
@MainActor
protocol MapOverlayLayer: AnyObject {
    var overlays: [any MKOverlay] { get }
    var level: MKOverlayLevel { get }

    /// Returns nil for overlays that belong to another layer.
    func renderer(for overlay: any MKOverlay) -> MKOverlayRenderer?

    /// Called after the user pans or zooms, so the layer can load what is now visible.
    func visibleMapRectDidChange(_ rect: MKMapRect)
}
