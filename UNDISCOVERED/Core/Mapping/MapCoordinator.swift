import MapKit
import Observation

/// Owns map behavior. Views send it intents; it drives the `MKMapView`.
@MainActor
@Observable
final class MapCoordinator: NSObject {
    private(set) var presentation = MapConfiguration.defaultPresentation
    private(set) var isFollowingUser = false

    @ObservationIgnored private weak var mapView: MKMapView?
    @ObservationIgnored private var layers: [any MapOverlayLayer] = []
    @ObservationIgnored private var hasCenteredOnUser = false

    // MARK: Connecting

    func connect(_ mapView: MKMapView) {
        self.mapView = mapView
        mapView.delegate = self
        mapView.preferredConfiguration = presentation.makeConfiguration()
        layers.forEach(addOverlays)
    }

    func attach(_ layer: any MapOverlayLayer) {
        layers.append(layer)
        addOverlays(of: layer)
    }

    // MARK: Intents

    func setPresentation(_ newValue: MapPresentation) {
        guard newValue != presentation else { return }
        presentation = newValue
        mapView?.preferredConfiguration = newValue.makeConfiguration()
    }

    func setUserLocationVisible(_ isVisible: Bool) {
        guard let mapView, mapView.showsUserLocation != isVisible else { return }
        mapView.showsUserLocation = isVisible
        if isVisible, !hasCenteredOnUser {
            hasCenteredOnUser = true
            recenter()
        }
    }

    /// Follows the user until they pan away. If there is no position yet, the map moves once
    /// Core Location delivers a real one.
    func recenter() {
        mapView?.setUserTrackingMode(.follow, animated: true)
    }

    func zoomIn() { zoom(by: 1 / MapConfiguration.zoomFactor) }
    func zoomOut() { zoom(by: MapConfiguration.zoomFactor) }

    // MARK: Private

    private func zoom(by factor: Double) {
        guard let mapView, let camera = mapView.camera.copy() as? MKMapCamera else { return }
        let range = MapConfiguration.cameraDistanceRange
        camera.centerCoordinateDistance = min(
            max(camera.centerCoordinateDistance * factor, range.lowerBound),
            range.upperBound
        )
        mapView.setCamera(camera, animated: true)
    }

    private func addOverlays(of layer: any MapOverlayLayer) {
        mapView?.addOverlays(layer.overlays, level: layer.level)
    }
}

extension MapCoordinator: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool) {
        let isFollowing = mode != .none
        // MapKit can report this during a SwiftUI update, so publish the change afterwards.
        Task { @MainActor in self.isFollowingUser = isFollowing }
    }

    func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
        layers.forEach { $0.visibleMapRectDidChange(mapView.visibleMapRect) }
    }

    func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer {
        for layer in layers {
            if let renderer = layer.renderer(for: overlay) { return renderer }
        }
        return MKOverlayRenderer(overlay: overlay)
    }
}
