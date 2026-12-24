import Foundation
import Observation

@MainActor
@Observable
final class MyWorldViewModel {
    private(set) var stats: ExplorerStats = .empty
    /// Visited countries, first visited first. Phase 3+ can add per-country progress here.
    private(set) var countries: [VisitedPlace] = []
    private(set) var hasLoaded = false
    private(set) var errorMessage: String?

    @ObservationIgnored private let statistics: any StatisticsRepository
    @ObservationIgnored private let places: any PlaceRepository
    private let formatter: MetricFormatter

    init(statistics: any StatisticsRepository, places: any PlaceRepository, formatter: MetricFormatter) {
        self.statistics = statistics
        self.places = places
        self.formatter = formatter
    }

    var showsEmptyState: Bool { hasLoaded && !stats.hasDiscoveries }
    var worldPercent: String { formatter.percent(fraction: stats.worldLandFraction) }

    var items: [StatGrid.Item] {
        [
            .init(title: "Cells discovered", value: formatter.count(stats.discoveredCells), symbolName: "hexagon"),
            .init(
                title: "Estimated land area",
                value: formatter.area(squareMeters: stats.discoveredAreaSquareMeters),
                symbolName: "square.dashed"
            ),
            .init(
                title: "Distance traveled",
                value: formatter.distance(meters: stats.distanceMeters),
                symbolName: "figure.walk"
            ),
            .init(title: "Journeys", value: formatter.count(stats.journeys), symbolName: "flag"),
            .init(title: "Countries", value: formatter.count(stats.countries), symbolName: "globe.americas"),
            .init(title: "Cities visited", value: formatter.count(stats.cities), symbolName: "building.2"),
        ]
    }

    func load() async {
        do {
            stats = try await statistics.refreshStats()
            countries = try await places.visitedPlaces().filter { $0.category == .country }
            errorMessage = nil
            hasLoaded = true
        } catch {
            errorMessage = "Your world couldn't be loaded. Open this tab again to retry."
        }
    }
}
