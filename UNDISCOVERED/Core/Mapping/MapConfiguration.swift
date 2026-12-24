import MapKit

/// The map looks a user can choose from.
enum MapPresentation: String, CaseIterable, Identifiable, Sendable {
    case hybrid
    case satellite
    case standard

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hybrid: "Hybrid"
        case .satellite: "Satellite"
        case .standard: "Standard"
        }
    }

    var symbolName: String {
        switch self {
        case .hybrid: "square.3.layers.3d"
        case .satellite: "globe.americas"
        case .standard: "map"
        }
    }

    /// Flat elevation keeps every overlay, including Phase 2's fog, on a single plane.
    @MainActor
    func makeConfiguration() -> MKMapConfiguration {
        switch self {
        case .hybrid: MKHybridMapConfiguration(elevationStyle: .flat)
        case .satellite: MKImageryMapConfiguration(elevationStyle: .flat)
        case .standard: MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        }
    }
}

enum MapConfiguration {
    static let defaultPresentation = MapPresentation.hybrid
    /// Each tap on a zoom button halves or doubles the camera distance.
    static let zoomFactor = 2.0
    static let cameraDistanceRange: ClosedRange<Double> = 200...40_000_000
}
