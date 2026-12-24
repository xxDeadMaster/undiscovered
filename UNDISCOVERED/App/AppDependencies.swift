import Foundation

/// Everything the features need, passed in explicitly. Tests build one with mocks.
@MainActor
struct AppDependencies {
    let discoveries: any DiscoveryRepository
    let journeys: any JourneyRepository
    let places: any PlaceRepository
    let statistics: any StatisticsRepository
    let profile: any ProfileRepository
    let dataManagement: any DataManagementRepository
    let achievements: AchievementService
    let location: any LocationServiceProtocol
    let tracking: TrackingController
    let formatter: MetricFormatter

    /// Phase 3 connects the real engine here, by passing a different `engine`.
    static func live(
        store: LocalStore,
        engine: any DiscoveryEngineProtocol = UnimplementedDiscoveryEngine()
    ) -> AppDependencies {
        let location = LocationManager()
        return AppDependencies(
            discoveries: store,
            journeys: store,
            places: store,
            statistics: store,
            profile: store,
            dataManagement: store,
            achievements: AchievementService(achievements: store, statistics: store),
            location: location,
            tracking: TrackingController(location: location, engine: engine, settingsRepository: store),
            formatter: MetricFormatter(units: .preferred(for: .current))
        )
    }
}

extension UnitSystem {
    /// The US and UK both use miles for travel distances.
    static func preferred(for locale: Locale) -> UnitSystem {
        locale.measurementSystem == .metric ? .metric : .imperial
    }
}
