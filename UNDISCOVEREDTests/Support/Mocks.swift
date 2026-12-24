import Foundation
@testable import UNDISCOVERED

@MainActor
final class MockLocationService: LocationServiceProtocol {
    var permissionState: LocationPermissionState
    private(set) var requestCount = 0

    init(_ permissionState: LocationPermissionState) { self.permissionState = permissionState }

    func refreshPermission() async {}
    func requestForegroundPermission() { requestCount += 1 }
}

/// Accepts or refuses sessions on demand. Never produces locations.
struct MockDiscoveryEngine: DiscoveryEngineProtocol {
    struct Failure: Error {}

    var availability = DiscoveryEngineAvailability.available
    var sessionID = UUID()
    var fails = false

    var events: AsyncStream<DiscoveryEvent> { AsyncStream { $0.finish() } }

    func startSession() async throws -> Journey.ID {
        if fails { throw Failure() }
        return sessionID
    }
    func pauseSession(_ id: Journey.ID) async throws { if fails { throw Failure() } }
    func resumeSession(_ id: Journey.ID) async throws { if fails { throw Failure() } }
    func endSession(_ id: Journey.ID) async throws { if fails { throw Failure() } }
}

/// In-memory stand-in for every small repository the view models use.
actor MockRepository: SettingsRepository, StatisticsRepository, JourneyRepository, PlaceRepository,
    AchievementRepository, ProfileRepository, DataManagementRepository {
    struct Failure: Error {}

    var settings = TrackingSettings.default
    var stats: ExplorerStats
    var storedJourneys: [Journey]
    var storedAchievements: [Achievement] = []
    var name = ExplorerProfile.defaultName
    var fails: Bool

    init(stats: ExplorerStats = .empty, journeys: [Journey] = [], fails: Bool = false) {
        self.stats = stats
        storedJourneys = journeys
        self.fails = fails
    }

    func setStats(_ stats: ExplorerStats) { self.stats = stats }
    private func check() throws { if fails { throw Failure() } }

    func trackingSettings() throws -> TrackingSettings { try check(); return settings }
    func saveTrackingSettings(_ settings: TrackingSettings) throws { try check(); self.settings = settings }

    func cachedStats() throws -> ExplorerStats { try check(); return stats }
    func refreshStats() throws -> ExplorerStats { try check(); return stats }

    func journeys() throws -> [Journey] { try check(); return storedJourneys }
    func journey(id: Journey.ID) throws -> Journey? { storedJourneys.first { $0.id == id } }
    func saveJourney(_ journey: Journey) throws { try check(); storedJourneys.append(journey) }
    func deleteJourney(id: Journey.ID) throws { storedJourneys.removeAll { $0.id == id } }
    func appendSamples(_ samples: [LocationSample], to id: Journey.ID) throws { try check() }
    func samples(for id: Journey.ID) throws -> [LocationSample] { [] }

    func visitedPlaces() throws -> [VisitedPlace] { try check(); return [] }
    func recordPlace(_ place: VisitedPlace) throws { try check() }

    func achievements() throws -> [Achievement] { try check(); return storedAchievements }
    func registerAchievements(_ definitions: [AchievementDefinition]) throws {
        try check()
        for definition in definitions where !storedAchievements.contains(where: { $0.id == definition.id }) {
            storedAchievements.append(
                Achievement(id: definition.id, title: definition.title, details: definition.details)
            )
        }
    }
    func unlockAchievement(id: String, at date: Date) throws {
        try check()
        guard let index = storedAchievements.firstIndex(where: { $0.id == id }) else { return }
        storedAchievements[index].unlockedAt = storedAchievements[index].unlockedAt ?? date
    }

    func profile() throws -> ExplorerProfile { try check(); return ExplorerProfile(name: name, createdAt: .distantPast) }
    func saveProfileName(_ name: String) throws { try check(); self.name = name }

    func deleteAllData() throws {
        try check()
        settings = .default
        stats = .empty
        storedJourneys = []
        storedAchievements = []
        name = ExplorerProfile.defaultName
    }
}

extension MetricFormatter {
    static let testMetric = MetricFormatter(units: .metric, locale: Locale(identifier: "en_US"))
    static let testImperial = MetricFormatter(units: .imperial, locale: Locale(identifier: "en_US"))
}

enum Fixture {
    static let date = Date(timeIntervalSince1970: 1_750_000_000)

    static func cell(_ id: String, visits: Int = 1, area: Double = 100) -> DiscoveredCell {
        DiscoveredCell(
            id: id, firstDiscoveredAt: date, lastVisitedAt: date,
            discoveryType: .manualSession, visitCount: visits, areaSquareMeters: area
        )
    }

    static func visit(_ id: String, at date: Date = date, journeyID: UUID? = nil) -> CellVisit {
        CellVisit(cellID: id, date: date, discoveryType: .manualSession, areaSquareMeters: 100, journeyID: journeyID)
    }

    static func place(_ id: String, _ category: PlaceCategory, at date: Date = date) -> VisitedPlace {
        VisitedPlace(
            id: id, name: id, category: category,
            coordinate: GeoCoordinate(latitude: 1, longitude: 2), firstVisitedAt: date
        )
    }
}
