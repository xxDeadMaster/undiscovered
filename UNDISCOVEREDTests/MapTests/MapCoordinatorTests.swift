import MapKit
import XCTest
@testable import UNDISCOVERED

@MainActor
final class MapCoordinatorTests: XCTestCase {
    private let grid = H3GridManager()

    private func wait(_ message: String, until condition: () -> Bool) async throws {
        for _ in 0..<200 where !condition() { try await Task.sleep(nanoseconds: 20_000_000) }
        XCTAssertTrue(condition(), message)
    }

    func testFogFollowsTheEngine() async throws {
        let engine = DiscoveryEngine(repository: MockRepository())
        let home = try XCTUnwrap(grid.cell(containing: Fixture.chicago, resolution: 10))
        try await engine.discover([home], type: .manualSession)

        let coordinator = MapCoordinator()
        let mapView = MKMapView(frame: CGRect(x: 0, y: 0, width: 390, height: 800))
        coordinator.connect(mapView)
        coordinator.show(engine)
        let fog = try XCTUnwrap(coordinator.fog)
        XCTAssertTrue(mapView.overlays.contains { $0 is FogOverlay })
        try await wait("Stored cells appear") { fog.index.count == 1 }
        XCTAssertEqual(fog.activeRevealCount, 0, "Stored cells appear without animation")

        try await engine.discover(grid.disk(around: home, rings: 1), type: .manualSession)
        try await wait("New cells open") { fog.index.count == 7 }

        let other = DiscoveryEngine(repository: MockRepository())
        coordinator.show(other)
        try await wait("Switching engines replaces the cells") { fog.index.count == 0 }
        XCTAssertEqual(mapView.overlays.filter { $0 is FogOverlay }.count, 1)
    }

    func testRevealAnimatesOnceAndCleansUp() async throws {
        var configuration = DiscoveryConfiguration.standard
        configuration.fog.revealDuration = 0.3
        let fog = FogLayer(grid: grid, configuration: configuration)
        let mapView = MKMapView(frame: CGRect(x: 0, y: 0, width: 390, height: 800))
        fog.didAttach(to: mapView)
        let home = try XCTUnwrap(grid.cell(containing: Fixture.chicago, resolution: 10))

        await fog.reveal(grid.disk(around: home, rings: 2))
        XCTAssertEqual(fog.activeRevealCount, 1, "Nineteen adjacent cells share one animation")
        XCTAssertEqual(mapView.overlays.count, 1)
        try await wait("The temporary overlay is removed") { fog.activeRevealCount == 0 }
        XCTAssertEqual(mapView.overlays.count, 0)

        await fog.reveal([home])
        XCTAssertEqual(fog.activeRevealCount, 0, "A known cell never animates again")
    }

    func testHugeBatchSkipsTheAnimation() async throws {
        let fog = FogLayer(grid: grid, configuration: .standard)
        fog.didAttach(to: MKMapView())
        let home = try XCTUnwrap(grid.cell(containing: Fixture.chicago, resolution: 10))
        await fog.reveal(grid.disk(around: home, rings: 20))
        XCTAssertEqual(fog.index.count, 1_261)
        XCTAssertEqual(fog.activeRevealCount, 0)
    }
}
