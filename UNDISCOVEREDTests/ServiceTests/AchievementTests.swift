import XCTest
@testable import UNDISCOVERED

final class AchievementTests: XCTestCase {
    private let engine = AchievementEngine()

    func testCatalogHasTheSevenAchievementsWithUniqueIDs() {
        XCTAssertEqual(AchievementCatalog.all.map(\.title), [
            "First Steps", "Explorer", "Adventurer", "Wanderer",
            "City Explorer", "Road Tripper", "World Traveler",
        ])
        XCTAssertEqual(Set(AchievementCatalog.all.map(\.id)).count, 7)
    }

    func testNothingIsEarnedWithoutData() {
        XCTAssertEqual(engine.newlyEarnedIDs(stats: .empty, existing: []), [])
        XCTAssertTrue(engine.progress(stats: .empty, existing: []).allSatisfy { !$0.isUnlocked })
    }

    func testThresholds() {
        func earned(_ change: (inout ExplorerStats) -> Void) -> [String] {
            var stats = ExplorerStats.empty
            change(&stats)
            return engine.newlyEarnedIDs(stats: stats, existing: [])
        }
        XCTAssertEqual(earned { $0.discoveredCells = 1 }, ["first-steps"])
        XCTAssertEqual(earned { $0.discoveredCells = 99 }, ["first-steps"])
        XCTAssertEqual(earned { $0.discoveredCells = 10_000 }, ["first-steps", "explorer", "adventurer", "wanderer"])
        XCTAssertEqual(earned { $0.neighborhoods = 10 }, ["city-explorer"])
        XCTAssertEqual(earned { $0.distanceMeters = 160_934 }, [])
        XCTAssertEqual(earned { $0.distanceMeters = 160_934.4 }, ["road-tripper"])
        XCTAssertEqual(earned { $0.countries = 1 }, [], "The starting country is not a new one")
        XCTAssertEqual(earned { $0.countries = 2 }, ["world-traveler"])
    }

    func testServiceUnlocksOnceAndKeepsTheUnlock() async throws {
        var stats = ExplorerStats.empty
        stats.discoveredCells = 1
        let repository = MockRepository(stats: stats)
        let first = AchievementService(achievements: repository, statistics: repository, now: { Fixture.date })
        let unlocked = try await first.evaluate().filter(\.isUnlocked)
        XCTAssertEqual(unlocked.map(\.id), ["first-steps"])

        await repository.setStats(.empty)
        let later = AchievementService(achievements: repository, statistics: repository, now: { .distantFuture })
        let after = try await later.evaluate().filter(\.isUnlocked)
        XCTAssertEqual(after.first?.unlockedAt, Fixture.date)
    }
}
