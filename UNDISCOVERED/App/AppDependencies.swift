import Foundation

/// Everything the features need, passed in explicitly. Tests build one with mocks.
@MainActor
struct AppDependencies {
    let discovery: DiscoverySource
    let journeys: any JourneyRepository
    let places: any PlaceRepository
    let statistics: any StatisticsRepository
    let profile: any ProfileRepository
    let dataManagement: any DataManagementRepository
    let achievements: AchievementService
    let location: any LocationServiceProtocol
    let tracking: TrackingController
    let formatter: MetricFormatter

    /// Phase 3 connects GPS recording here, by passing a different `recorder`.
    /// `testStore` is nil in builds without developer tools.
    static func live(
        store: LocalStore,
        testStore: LocalStore? = nil,
        recorder: any SessionRecorderProtocol = UnimplementedSessionRecorder()
    ) -> AppDependencies {
        let location = LocationManager()
        return AppDependencies(
            discovery: DiscoverySource(
                real: DiscoveryEngine(repository: store),
                test: testStore.map { TestDiscoveries(repository: $0, dataManagement: $0) }
            ),
            journeys: store,
            places: store,
            statistics: store,
            profile: store,
            dataManagement: store,
            achievements: AchievementService(achievements: store, statistics: store),
            location: location,
            tracking: TrackingController(location: location, recorder: recorder, settingsRepository: store),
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
