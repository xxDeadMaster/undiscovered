import MapKit
import SwiftUI

/// Bridges MapKit's `MKMapView`, which is needed for Phase 2: SwiftUI's own `Map` has no way to
/// plug in a custom overlay renderer. All behavior lives in `MapCoordinator`.
struct ExplorationMapView: UIViewRepresentable {
    let coordinator: MapCoordinator
    let showsUserLocation: Bool
    /// Space covered by the panel, so Apple's map attribution stays visible above it.
    let bottomInset: CGFloat

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.overrideUserInterfaceStyle = .dark
        mapView.showsCompass = false
        mapView.isPitchEnabled = false
        mapView.accessibilityIdentifier = "exploration-map"
        coordinator.connect(mapView)
        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        if mapView.layoutMargins.bottom != bottomInset {
            mapView.layoutMargins.bottom = bottomInset
        }
        coordinator.setUserLocationVisible(showsUserLocation)
    }
}
