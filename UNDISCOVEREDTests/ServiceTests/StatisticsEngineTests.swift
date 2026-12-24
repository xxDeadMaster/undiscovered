import XCTest
@testable import UNDISCOVERED

final class StatisticsEngineTests: XCTestCase {
    private let engine = StatisticsEngine()

    func testNoDataGivesZeroes() {
        XCTAssertEqual(engine.stats(cells: [], journeys: [], places: []), .empty)
        XCTAssertFalse(ExplorerStats.empty.hasDiscoveries)
    }

    func testTotals() {
        let stats = engine.stats(
            cells: [Fixture.cell(1, visits: 3, area: 100), Fixture.cell(2, visits: 1, area: 50)],
            journeys: [
                Journey(startDate: Fixture.date, distanceMeters: 1_000, status: .completed),
                Journey(startDate: Fixture.date, distanceMeters: 500, status: .completed),
                Journey(startDate: Fixture.date, distanceMeters: 9_999, status: .recording),
            ],
            places: [
                Fixture.place("us", .country), Fixture.place("chi", .city),
                Fixture.place("nyc", .city), Fixture.place("loop", .neighborhood),
            ]
        )
        XCTAssertEqual(stats.discoveredCells, 2)
        XCTAssertEqual(stats.visits, 4)
        XCTAssertEqual(stats.discoveredAreaSquareMeters, 150)
        XCTAssertEqual(stats.journeys, 2, "A journey in progress is not counted yet")
        XCTAssertEqual(stats.distanceMeters, 1_500)
        XCTAssertEqual(stats.countries, 1)
        XCTAssertEqual(stats.cities, 2)
        XCTAssertEqual(stats.neighborhoods, 1)
    }

    func testDevelopmentTestCellsAreNeverCounted() {
        let stats = engine.stats(cells: [Fixture.cell(1, type: .developmentTest)], journeys: [], places: [])
        XCTAssertEqual(stats, .empty)
    }

    func testWorldFractionStaysBetweenZeroAndOne() {
        var stats = ExplorerStats.empty
        stats.discoveredAreaSquareMeters = ExplorerStats.earthLandAreaSquareMeters * 2
        XCTAssertEqual(stats.worldLandFraction, 1)
    }
}
