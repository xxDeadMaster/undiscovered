#if DEVELOPER_TOOLS
import Foundation
import Observation

@MainActor
@Observable
final class DeveloperToolsViewModel {
    struct Target: Equatable {
        let cell: CellID
        let coordinate: GeoCoordinate
        let resolution: Int
        let areaSquareMeters: Double
        let boundary: [GeoCoordinate]
    }

    var resolution = DiscoveryConfiguration.standard.cells.resolution
    private(set) var targetState = CellState.undiscovered
    private(set) var newThisSession = 0
    private(set) var isWorking = false
    private(set) var errorMessage: String?

    private let source: DiscoverySource
    private let map: MapCoordinator

    init(source: DiscoverySource, map: MapCoordinator) {
        self.source = source
        self.map = map
    }

    var showsTestData: Bool {
        get { source.showsTestData }
        set { source.setShowsTestData(newValue) }
    }

    /// The cell under the center of the map.
    var target: Target? {
        guard let coordinate = map.center,
              let cell = grid.cell(containing: coordinate, resolution: resolution) else { return nil }
        return Target(
            cell: cell,
            coordinate: coordinate,
            resolution: resolution,
            areaSquareMeters: grid.areaSquareMeters(of: cell),
            boundary: grid.boundary(of: cell)
        )
    }

    func refreshState() async {
        guard let target, let engine = source.test?.engine else { return }
        targetState = (try? await engine.state(of: target.cell)) ?? .undiscovered
        newThisSession = (try? await engine.statistics())?.newThisSession ?? 0
    }

    func zoomToCell() {
        guard let target else { return }
        map.move(to: target.coordinate, distanceMeters: 2_500, animated: true)
    }

    func discoverCenter() async { await discover { [$0] } }
    func discoverNeighbors() async { await discover { grid.neighbors(of: $0) } }

    func discoverRegion() async {
        await discover { grid.disk(around: $0, rings: DiscoveryConfiguration.standard.cells.testRegionRings) }
    }

    /// Fills the smallest disk with at least `count` cells, for performance checks.
    func fill(count: Int) async {
        let rings = Int(((Double(count) / 3).squareRoot()).rounded(.up))
        await discover { Array(grid.disk(around: $0, rings: rings).prefix(count)) }
    }

    func markVisited() async {
        guard let target else { return }
        await perform { try await $0.engine.markVisited(target.cell) }
    }

    func reset() async { await perform { try await $0.reset() } }

    private var grid: any GeographicGrid { source.real.grid }

    private func discover(_ cells: (CellID) -> [CellID]) async {
        guard let target else { return }
        let selection = cells(target.cell)
        await perform { try await $0.discover(selection) }
    }

    private func perform(_ action: (TestDiscoveries) async throws -> Void) async {
        guard let test = source.test, !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        // Results of a test action should be visible on the map.
        source.setShowsTestData(true)
        do {
            try await action(test)
            errorMessage = nil
        } catch DiscoveryError.notDiscovered {
            errorMessage = "Discover this cell before marking it visited."
        } catch {
            errorMessage = "The test action failed: \(error.localizedDescription)"
        }
        await refreshState()
    }
}
#endif
