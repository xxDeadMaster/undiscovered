import Foundation

struct GeoCoordinate: Hashable, Codable, Sendable {
    let latitude: Double
    let longitude: Double
}

/// One GPS reading. A journey's ordered samples form its route.
struct LocationSample: Hashable, Sendable {
    let coordinate: GeoCoordinate
    /// Radius of uncertainty in meters. Negative values mean the reading is invalid.
    let horizontalAccuracy: Double
    let timestamp: Date
}
