import SwiftData
import XCTest
@testable import UNDISCOVERED

final class LocalStoreTests: XCTestCase {
    private func makeStore() async throws -> LocalStore {
        try await PersistenceController.openStore(.inMemory)
    }

    func testNewDatabaseIsEmpty() async throws {
        let store = try await makeStore()
        let count = try await store.discoveredCellCount()
        let journeys = try await store.journeys()
        let stats = try await store.refreshStats()
        let settings = try await store.trackingSettings()
        XCTAssertEqual(count, 0)
        XCTAssertEqual(journeys, [])
        XCTAssertEqual(stats, .empty)
        XCTAssertEqual(settings, .default)
    }

    func testDataSurvivesReopeningTheDatabase() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let configuration = DatabaseConfiguration.file(folder.appendingPathComponent("test.store"))

        var journey = Journey(startDate: Fixture.date, distanceMeters: 1_200, duration: 600, status: .completed)
        journey.startPlaceName = "The Loop"
        do {
            let store = try await PersistenceController.openStore(configuration)
            try await store.saveJourney(journey)
            try await store.saveProfileName("Nova")
        }

        let reopened = try await PersistenceController.openStore(configuration)
        let journeys = try await reopened.journeys()
        let profile = try await reopened.profile()
        XCTAssertEqual(journeys, [journey])
        XCTAssertEqual(profile.name, "Nova")
    }

    func testRepeatVisitsNeverDuplicateACell() async throws {
        let store = try await makeStore()
        let earlier = Fixture.date.addingTimeInterval(-60)
        let later = Fixture.date.addingTimeInterval(60)

        let first = try await store.recordVisit(Fixture.visit("a"))
        let second = try await store.recordVisit(Fixture.visit("a", at: later))
        try await store.recordVisit(Fixture.visit("a", at: earlier))

        let cells = try await store.discoveredCells()
        XCTAssertEqual(first, .newlyDiscovered)
        XCTAssertEqual(second, .revisited)
        XCTAssertEqual(cells.count, 1)
        XCTAssertEqual(cells.first?.visitCount, 3)
        XCTAssertEqual(cells.first?.firstDiscoveredAt, earlier)
        XCTAssertEqual(cells.first?.lastVisitedAt, later)
    }

    func testConcurrentVisitsNeverDuplicateACell() async throws {
        let store = try await makeStore()
        try await withThrowingTaskGroup(of: Void.self) { group in
            for _ in 0..<50 {
                group.addTask { try await store.recordVisit(Fixture.visit("a")) }
            }
            try await group.waitForAll()
        }
        let cells = try await store.discoveredCells()
        XCTAssertEqual(cells.count, 1)
        XCTAssertEqual(cells.first?.visitCount, 50)
    }

    func testJourneySaveUpdatesInPlaceAndCountsItsCells() async throws {
        let store = try await makeStore()
        var journey = Journey(startDate: Fixture.date)
        try await store.saveJourney(journey)
        try await store.recordVisit(Fixture.visit("a", journeyID: journey.id))
        try await store.recordVisit(Fixture.visit("b", journeyID: journey.id))

        journey.status = .completed
        journey.distanceMeters = 2_000
        try await store.saveJourney(journey)

        let journeys = try await store.journeys()
        XCTAssertEqual(journeys.count, 1)
        XCTAssertEqual(journeys.first?.distanceMeters, 2_000)
        XCTAssertEqual(journeys.first?.newCellCount, 2)
    }

    func testDeletingAJourneyRemovesItsRouteAndKeepsDiscoveries() async throws {
        let store = try await makeStore()
        let journey = Journey(startDate: Fixture.date)
        try await store.saveJourney(journey)
        try await store.recordVisit(Fixture.visit("a", journeyID: journey.id))
        let samples = [30.0, 10.0, 20.0].map { offset in
            LocationSample(
                coordinate: GeoCoordinate(latitude: 41.88, longitude: -87.63),
                horizontalAccuracy: 5,
                timestamp: Fixture.date.addingTimeInterval(offset)
            )
        }
        try await store.appendSamples(samples, to: journey.id)
        let route = try await store.samples(for: journey.id)
        XCTAssertEqual(route, samples.sorted { $0.timestamp < $1.timestamp })

        try await store.deleteJourney(id: journey.id)
        let journeys = try await store.journeys()
        let isDiscovered = try await store.isDiscovered("a")
        XCTAssertEqual(journeys, [])
        XCTAssertTrue(isDiscovered)

        let remaining = try ModelContext(store.modelContainer)
            .fetchCount(FetchDescriptor<LocationSampleRecord>())
        XCTAssertEqual(remaining, 0)
    }

    func testVisitToAnUnknownJourneySavesNothing() async throws {
        let store = try await makeStore()
        let missing = UUID()
        do {
            try await store.recordVisit(Fixture.visit("a", journeyID: missing))
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? RepositoryError, .journeyNotFound(missing))
        }
        let count = try await store.discoveredCellCount()
        XCTAssertEqual(count, 0)
    }

    func testAchievementsPersistAndKeepTheirFirstUnlockDate() async throws {
        let store = try await makeStore()
        try await store.registerAchievements(AchievementCatalog.all)
        try await store.registerAchievements(AchievementCatalog.all)
        let registered = try await store.achievements()
        XCTAssertEqual(registered.count, 7)
        XCTAssertTrue(registered.allSatisfy { !$0.isUnlocked })

        try await store.unlockAchievement(id: "explorer", at: Fixture.date)
        try await store.unlockAchievement(id: "explorer", at: .distantFuture)
        let explorer = try await store.achievements().first { $0.id == "explorer" }
        XCTAssertEqual(explorer?.unlockedAt, Fixture.date)
    }

    func testStatsComeFromStoredRecordsAndAreCached() async throws {
        let store = try await makeStore()
        try await store.recordVisit(Fixture.visit("a"))
        try await store.recordVisit(Fixture.visit("b"))
        try await store.saveJourney(Journey(startDate: Fixture.date, distanceMeters: 750, status: .completed))
        try await store.recordPlace(Fixture.place("us", .country))
        try await store.recordPlace(Fixture.place("us", .country))

        let stats = try await store.refreshStats()
        let cached = try await store.cachedStats()
        XCTAssertEqual(stats.discoveredCells, 2)
        XCTAssertEqual(stats.discoveredAreaSquareMeters, 200)
        XCTAssertEqual(stats.distanceMeters, 750)
        XCTAssertEqual(stats.countries, 1)
        XCTAssertEqual(cached, stats)
    }

    func testDeleteAllDataLeavesACleanDatabase() async throws {
        let store = try await makeStore()
        let journey = Journey(startDate: Fixture.date)
        try await store.saveJourney(journey)
        try await store.recordVisit(Fixture.visit("a", journeyID: journey.id))
        try await store.recordPlace(Fixture.place("us", .country))
        try await store.registerAchievements(AchievementCatalog.all)
        try await store.saveTrackingSettings(TrackingSettings(trackingPaused: true))
        try await store.saveProfileName("Nova")

        try await store.deleteAllData()

        let stats = try await store.refreshStats()
        let achievements = try await store.achievements()
        let settings = try await store.trackingSettings()
        let profile = try await store.profile()
        XCTAssertEqual(stats, .empty)
        XCTAssertEqual(achievements, [])
        XCTAssertEqual(settings, .default)
        XCTAssertEqual(profile.name, ExplorerProfile.defaultName)
    }
}
