import Foundation
import SwiftData

/// Cached totals. The source of truth is always the cells, journeys and places.
@Model
final class ExplorerStatsRecord {
    var discoveredCells: Int
    var distanceMeters: Double
    var journeys: Int
    var visits: Int
    var discoveredAreaSquareMeters: Double
    var countries: Int
    var cities: Int
    var neighborhoods: Int

    init(_ stats: ExplorerStats) {
        discoveredCells = stats.discoveredCells
        distanceMeters = stats.distanceMeters
        journeys = stats.journeys
        visits = stats.visits
        discoveredAreaSquareMeters = stats.discoveredAreaSquareMeters
        countries = stats.countries
        cities = stats.cities
        neighborhoods = stats.neighborhoods
    }

    func update(from stats: ExplorerStats) {
        discoveredCells = stats.discoveredCells
        distanceMeters = stats.distanceMeters
        journeys = stats.journeys
        visits = stats.visits
        discoveredAreaSquareMeters = stats.discoveredAreaSquareMeters
        countries = stats.countries
        cities = stats.cities
        neighborhoods = stats.neighborhoods
    }

    var domain: ExplorerStats {
        ExplorerStats(
            discoveredCells: discoveredCells,
            distanceMeters: distanceMeters,
            journeys: journeys,
            visits: visits,
            discoveredAreaSquareMeters: discoveredAreaSquareMeters,
            countries: countries,
            cities: cities,
            neighborhoods: neighborhoods
        )
    }
}
