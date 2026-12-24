import Foundation

/// Lifetime totals, always derived from stored discoveries, journeys and places.
struct ExplorerStats: Equatable, Sendable {
    var discoveredCells = 0
    var distanceMeters: Double = 0
    var journeys = 0
    var visits = 0
    var discoveredAreaSquareMeters: Double = 0
    var countries = 0
    var cities = 0
    var neighborhoods = 0

    static let empty = ExplorerStats()

    /// Earth's land surface, about 148.94 million km².
    static let earthLandAreaSquareMeters: Double = 148_940_000 * 1_000_000

    /// Share of Earth's land discovered, from 0 to 1.
    var worldLandFraction: Double {
        min(max(discoveredAreaSquareMeters / Self.earthLandAreaSquareMeters, 0), 1)
    }

    var hasDiscoveries: Bool { discoveredCells > 0 }
}
