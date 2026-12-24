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

    func testRepeatDiscoveriesNeverDuplicateACell() async throws {
        let store = try await makeStore()
        let first = try await store.discover([Fixture.discovery(1), Fixture.discovery(2), Fixture.discovery(1)])
        let second = try await store.discover([Fixture.discovery(2, at: .distantFuture), Fixture.discovery(3)])
        let cells = try await store.discoveredCells()
        XCTAssertEqual(first.map(\.rawValue), [1, 2])
        XCTAssertEqual(second.map(\.rawValue), [3])
        XCTAssertEqual(cells.count, 3)
        XCTAssertEqual(cells.first { $0.id.rawValue == 2 }?.firstDiscoveredAt, Fixture.date)
    }

    func testConcurrentDiscoveriesNeverDuplicateACell() async throws {
        let store = try await makeStore()
        let added = try await withThrowingTaskGroup(of: Int.self) { group in
            for _ in 0..<50 {
                group.addTask { try await store.discover([Fixture.discovery(1)]).count }
            }
            return try await group.reduce(0, +)
        }
        let count = try await store.discoveredCellCount()
        XCTAssertEqual(added, 1)
        XCTAssertEqual(count, 1)
    }

    func testDiscoveredIsNotVisitedUntilMarked() async throws {
        let store = try await makeStore()
        try await store.discover([Fixture.discovery(1)])
        let discovered = try await store.discoveredCells().first
        XCTAssertEqual(discovered?.state, .discovered)
        XCTAssertNil(discovered?.lastVisitedAt)

        let visit = Fixture.date.addingTimeInterval(60)
        try await store.markVisited(CellID(rawValue: 1), at: visit)
        try await store.markVisited(CellID(rawValue: 1), at: Fixture.date)
        let visited = try await store.discoveredCells().first
        XCTAssertEqual(visited?.state, .visited)
        XCTAssertEqual(visited?.visitCount, 2)
        XCTAssertEqual(visited?.lastVisitedAt, visit)
    }

    func testMarkingAnUnknownCellVisitedFails() async throws {
        let store = try await makeStore()
        do {
            try await store.markVisited(CellID(rawValue: 9), at: Fixture.date)
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? RepositoryError, .cellNotFound(CellID(rawValue: 9)))
        }
    }

    func testDiscoveriesSurviveReopeningTheDatabase() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let configuration = DatabaseConfiguration.file(folder.appendingPathComponent("test.store"))
        let grid = H3GridManager()
        let cell = try XCTUnwrap(grid.cell(containing: Fixture.chicago, resolution: 10))
        do {
            let engine = DiscoveryEngine(repository: try await PersistenceController.openStore(configuration))
            try await engine.discover(grid.disk(around: cell, rings: 1), type: .manualSession)
            try await engine.markVisited(cell)
        }

        let reopened = DiscoveryEngine(repository: try await PersistenceController.openStore(configuration))
        let stats = try await reopened.statistics()
        let state = try await reopened.state(of: cell)
        XCTAssertEqual(stats.discoveredCells, 7)
        XCTAssertEqual(stats.visitedCells, 1)
        XCTAssertEqual(stats.newThisSession, 0, "Earlier discoveries are not new")
        XCTAssertEqual(state, .visited)
    }

    func testLargeBatchIsStoredOnce() async throws {
        let store = try await makeStore()
        let batch = (1...10_000).map { Fixture.discovery($0) }
        let start = Date()
        let added = try await store.discover(batch).count
        print("PERF store 10,000 cells: \(Int(Date().timeIntervalSince(start) * 1000)) ms")
        let secondStart = Date()
        let repeated = try await store.discover(batch).count
        print("PERF reject 10,000 duplicates: \(Int(Date().timeIntervalSince(secondStart) * 1000)) ms")
        XCTAssertEqual(added, 10_000)
        XCTAssertEqual(repeated, 0)
    }

    func testJourneySaveUpdatesInPlaceAndCountsItsCells() async throws {
        let store = try await makeStore()
        var journey = Journey(startDate: Fixture.date)
        try await store.saveJourney(journey)
        try await store.discover([Fixture.discovery(1, journeyID: journey.id)])
        try await store.discover([Fixture.discovery(2, journeyID: journey.id)])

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
        try await store.discover([Fixture.discovery(1, journeyID: journey.id)])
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
        let isDiscovered = try await store.isDiscovered(CellID(rawValue: 1))
        XCTAssertEqual(journeys, [])
        XCTAssertTrue(isDiscovered)

        let remaining = try ModelContext(store.modelContainer)
            .fetchCount(FetchDescriptor<LocationSampleRecord>())
        XCTAssertEqual(remaining, 0)
    }

    func testDiscoveryDuringAnUnknownJourneySavesNothing() async throws {
        let store = try await makeStore()
        let missing = UUID()
        do {
            try await store.discover([Fixture.discovery(1, journeyID: missing)])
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
        try await store.discover([Fixture.discovery(1)])
        try await store.discover([Fixture.discovery(2)])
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
        try await store.discover([Fixture.discovery(1, journeyID: journey.id)])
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
