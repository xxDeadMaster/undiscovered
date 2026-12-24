import XCTest
@testable import UNDISCOVERED

final class DiscoveryEngineTests: XCTestCase {
    private let grid = H3GridManager()
    private var home: CellID { grid.cell(containing: Fixture.chicago, resolution: 10)! }

    func testEverythingStartsUndiscovered() async throws {
        let engine = DiscoveryEngine(repository: MockRepository())
        let state = try await engine.state(of: home)
        let stats = try await engine.statistics()
        XCTAssertEqual(state, .undiscovered)
        XCTAssertEqual(stats, DiscoveryStatistics())
    }

    func testDiscoveringThenVisiting() async throws {
        let engine = DiscoveryEngine(repository: MockRepository())
        let added = try await engine.discover([home], type: .manualSession)
        let discovered = try await engine.state(of: home)
        XCTAssertEqual(added, [home])
        XCTAssertEqual(discovered, .discovered, "Discovering never implies a visit")

        try await engine.markVisited(home)
        try await engine.markVisited(home)
        let visited = try await engine.state(of: home)
        let stats = try await engine.statistics()
        XCTAssertEqual(visited, .visited)
        XCTAssertEqual(stats.visitedCells, 1)
        XCTAssertEqual(stats.areaSquareMeters, 15_174, accuracy: 1)
    }

    func testUndiscoveredCellCannotBeVisited() async throws {
        let engine = DiscoveryEngine(repository: MockRepository())
        do {
            try await engine.markVisited(home)
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? DiscoveryError, .notDiscovered(home))
        }
    }

    func testDuplicatesAreIgnoredAndNeverAnnounced() async throws {
        let repository = MockRepository()
        let engine = DiscoveryEngine(repository: repository)
        var events = await engine.events().makeAsyncIterator()
        let neighbor = grid.neighbors(of: home)[0]

        try await engine.discover([home, home], type: .manualSession)
        let repeated = try await engine.discover([home], type: .manualSession)
        try await engine.discover([home, neighbor], type: .manualSession)

        XCTAssertEqual(repeated, [])
        let first = await events.next()
        let second = await events.next()
        XCTAssertEqual(first, .discovered([home]))
        XCTAssertEqual(second, .discovered([neighbor]), "Only the new cell is announced")
        let calls = await repository.discoverCallCount
        XCTAssertEqual(calls, 2, "A pure duplicate never reaches the database")
    }

    func testBatchIsOneWriteAndOneEvent() async throws {
        let repository = MockRepository()
        let engine = DiscoveryEngine(repository: repository)
        var events = await engine.events().makeAsyncIterator()
        let region = grid.disk(around: home, rings: 4)
        try await engine.discover(region, type: .manualSession)

        let calls = await repository.discoverCallCount
        XCTAssertEqual(calls, 1)
        guard case .discovered(let cells) = await events.next() else { return XCTFail("Expected an event") }
        XCTAssertEqual(Set(cells), Set(region))
        let stats = try await engine.statistics()
        XCTAssertEqual(stats.newThisSession, 61)
    }

    func testFailedWriteChangesNothing() async throws {
        let repository = MockRepository()
        let engine = DiscoveryEngine(repository: repository)
        _ = try await engine.statistics()
        await repository.setFails(true)
        do {
            try await engine.discover([home], type: .manualSession)
            XCTFail("Expected an error")
        } catch {}
        let state = try await engine.state(of: home)
        XCTAssertEqual(state, .undiscovered)
    }

    func testRegionQueries() async throws {
        let engine = DiscoveryEngine(repository: MockRepository())
        try await engine.discover(grid.disk(around: home, rings: 1), type: .manualSession)
        let near = GeoRegion(south: 41.86, north: 41.90, west: -87.65, east: -87.61)
        let far = GeoRegion(south: 10, north: 10.01, west: 10, east: 10.01)
        let continent = GeoRegion(south: 25, north: 50, west: -125, east: -65)

        let progress = try await engine.progress(in: near)
        let undiscovered = try await engine.undiscoveredCells(in: near)
        XCTAssertEqual(progress.discovered, 7)
        XCTAssertEqual(undiscovered.map { $0.count + 7 }, progress.total)
        let discovered = try await engine.discoveredCells(in: near)
        XCTAssertEqual(discovered.count, 7)
        let elsewhere = try await engine.progress(in: far)
        XCTAssertEqual(elsewhere.discovered, 0)

        let wide = try await engine.progress(in: continent)
        let wideList = try await engine.undiscoveredCells(in: continent)
        XCTAssertEqual(wide, RegionProgress(discovered: 7, total: nil))
        XCTAssertNil(wideList)
    }

    func testChangingResolutionKeepsEarlierDiscoveries() async throws {
        let repository = MockRepository()
        var coarse = DiscoveryConfiguration.standard
        coarse.cells.resolution = 9
        let large = grid.cell(containing: Fixture.chicago, resolution: 9)!
        try await DiscoveryEngine(repository: repository, configuration: coarse).discover([large], type: .manualSession)

        let engine = DiscoveryEngine(repository: repository)
        let state = try await engine.state(of: home)
        let added = try await engine.discover([home], type: .manualSession)
        let stats = try await engine.statistics()
        XCTAssertEqual(state, .discovered, "A smaller cell inside a discovered larger one is already open")
        XCTAssertEqual(added, [])
        XCTAssertEqual(stats.discoveredCells, 1)
    }

    func testReloadAfterDeletion() async throws {
        let repository = MockRepository()
        let engine = DiscoveryEngine(repository: repository)
        try await engine.discover([home], type: .manualSession)
        var events = await engine.events().makeAsyncIterator()
        try await repository.deleteAllData()
        try await engine.reload()
        let event = await events.next()
        let stats = try await engine.statistics()
        XCTAssertEqual(event, .reloaded)
        XCTAssertEqual(stats, DiscoveryStatistics())
    }
}
