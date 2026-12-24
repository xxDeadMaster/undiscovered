import MapKit
import Observation

/// Owns map behavior. Views send it intents; it drives the `MKMapView`.
@MainActor
@Observable
final class MapCoordinator: NSObject {
    private(set) var presentation = MapConfiguration.defaultPresentation
    private(set) var isFollowingUser = false
    /// True when the map is rotated or tilted away from north-up.
    private(set) var isTurned = false
    /// What the map shows. Updated when a movement ends, not on every frame.
    private(set) var visibleRegion: GeoRegion?
    private(set) var center: GeoCoordinate?

    @ObservationIgnored private weak var mapView: MKMapView?
    @ObservationIgnored private var layers: [any MapOverlayLayer] = []
    @ObservationIgnored private var hasCenteredOnUser = false
    @ObservationIgnored private(set) var fog: FogLayer?
    @ObservationIgnored private var discoveryUpdates: Task<Void, Never>?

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

    /// Shows an engine's discoveries as openings in the fog and keeps them current.
    /// Calling it again switches the map to another engine.
    func show(_ engine: any DiscoveryEngineProtocol) {
        let fog = fog ?? makeFog(for: engine)
        let previous = discoveryUpdates
        previous?.cancel()
        discoveryUpdates = Task { [weak self] in
            // Let the previous engine finish first, so its cells cannot land on this one's map.
            await previous?.value
            // Listen first, then read, so nothing discovered in between is missed.
            let events = await engine.events()
            await self?.showAll(from: engine, in: fog)
            for await event in events {
                guard !Task.isCancelled else { return }
                switch event {
                case .discovered(let cells): await fog.reveal(cells)
                case .reloaded: await self?.showAll(from: engine, in: fog)
                case .visited: break
                }
            }
        }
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

    func faceNorth() {
        changeCamera { camera in
            camera.heading = 0
            camera.pitch = 0
        }
    }

    func move(to coordinate: GeoCoordinate, distanceMeters: Double, animated: Bool) {
        mapView?.setUserTrackingMode(.none, animated: false)
        mapView?.setCamera(
            MKMapCamera(
                lookingAtCenter: coordinate.clLocation,
                fromDistance: distanceMeters,
                pitch: 0,
                heading: 0
            ),
            animated: animated
        )
    }

    // MARK: Private

    private func makeFog(for engine: any DiscoveryEngineProtocol) -> FogLayer {
        let layer = FogLayer(grid: engine.grid, configuration: engine.configuration)
        fog = layer
        attach(layer)
        return layer
    }

    private func showAll(from engine: any DiscoveryEngineProtocol, in fog: FogLayer) async {
        // On failure the map stays fully fogged. The Explore panel reports the same error.
        let cells = (try? await engine.allDiscoveredCells()) ?? []
        guard !Task.isCancelled else { return }
        await fog.show(cells)
    }

    private func zoom(by factor: Double) {
        changeCamera { camera in
            let range = MapConfiguration.cameraDistanceRange
            camera.centerCoordinateDistance = min(
                max(camera.centerCoordinateDistance * factor, range.lowerBound),
                range.upperBound
            )
        }
    }

    private func changeCamera(_ change: (MKMapCamera) -> Void) {
        guard let mapView, let camera = mapView.camera.copy() as? MKMapCamera else { return }
        change(camera)
        mapView.setCamera(camera, animated: true)
    }

    private func addOverlays(of layer: any MapOverlayLayer) {
        guard let mapView else { return }
        layer.didAttach(to: mapView)
        mapView.addOverlays(layer.overlays, level: layer.level)
    }

    private func updateViewport(_ mapView: MKMapView) {
        visibleRegion = GeoRegion(mapView.visibleMapRect)
        center = GeoCoordinate(mapView.centerCoordinate)
        isTurned = abs(mapView.camera.heading) > 0.5 || mapView.camera.pitch > 0.5
    }
}

extension MapCoordinator: MKMapViewDelegate {
    func mapView(_ mapView: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool) {
        let isFollowing = mode != .none
        // MapKit can report this during a SwiftUI update, so publish the change afterwards.
        Task { @MainActor in self.isFollowingUser = isFollowing }
    }

    func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
        Task { @MainActor in self.updateViewport(mapView) }
    }

    func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer {
        for layer in layers {
            if let renderer = layer.renderer(for: overlay) { return renderer }
        }
        return MKOverlayRenderer(overlay: overlay)
    }
}
