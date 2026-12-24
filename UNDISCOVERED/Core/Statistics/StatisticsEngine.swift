import Foundation

/// Pure calculation of lifetime totals from stored records.
struct StatisticsEngine: Sendable {
    func stats(
        cells: [DiscoveredCell],
        journeys: [Journey],
        places: [VisitedPlace]
    ) -> ExplorerStats {
        let cells = cells.filter { $0.discoveryType != .developmentTest }
        // Sessions still in progress are not part of the lifetime record yet.
        let completed = journeys.filter { $0.status == .completed }
        let placeCounts = Dictionary(grouping: places, by: \.category).mapValues { Set($0.map(\.id)).count }

        return ExplorerStats(
            discoveredCells: cells.count,
            distanceMeters: completed.reduce(0) { $0 + max($1.distanceMeters, 0) },
            journeys: completed.count,
            visits: cells.reduce(0) { $0 + $1.visitCount },
            discoveredAreaSquareMeters: cells.reduce(0) { $0 + $1.areaSquareMeters },
            countries: placeCounts[.country, default: 0],
            cities: placeCounts[.city, default: 0],
            neighborhoods: placeCounts[.neighborhood, default: 0]
        )
    }
}
