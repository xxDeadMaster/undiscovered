import Foundation

/// Tells the map and screens what changed.
enum DiscoveryEvent: Equatable, Sendable {
    /// One batch of newly revealed cells. Repeat discoveries are never reported.
    case discovered([CellID])
    case visited(CellID)
    /// Stored data was replaced or deleted. Read everything again.
    case reloaded
}

struct DiscoveryStatistics: Equatable, Sendable {
    var discoveredCells = 0
    var visitedCells = 0
    /// Total area of discovered cells. Includes water, so it is not a land area.
    var areaSquareMeters: Double = 0
    /// Cells first discovered since the app opened.
    var newThisSession = 0
}

struct RegionProgress: Equatable, Sendable {
    let discovered: Int
    /// Nil when the region is too large to count cell by cell.
    let total: Int?
}

enum DiscoveryError: Error, Equatable {
    case notDiscovered(CellID)
}

/// Knows which cells are discovered. Independent of GPS and of the map.
///
/// Phase 3 calls `discover` with cells from validated positions (use `grid.cells(along:)` for a
/// route), then `markVisited` for cells that meet its visit rules.
protocol DiscoveryEngineProtocol: Sendable {
    var grid: any GeographicGrid { get }
    var configuration: DiscoveryConfiguration { get }

    /// Reveals cells in one transaction and returns only the ones that are new.
    @discardableResult
    func discover(_ cells: [CellID], type: DiscoveryType, journeyID: Journey.ID?) async throws -> [CellID]

    /// Records a physical visit. The cell must already be discovered.
    func markVisited(_ cell: CellID) async throws

    func state(of cell: CellID) async throws -> CellState
    func allDiscoveredCells() async throws -> [CellID]
    /// Stored cells whose center lies in the region.
    func discoveredCells(in region: GeoRegion) async throws -> [CellID]
    /// Nil when the region is too large to list.
    func undiscoveredCells(in region: GeoRegion) async throws -> [CellID]?
    func statistics() async throws -> DiscoveryStatistics
    func progress(in region: GeoRegion) async throws -> RegionProgress

    /// Forgets what is in memory and reads storage again, after data was deleted elsewhere.
    func reload() async throws
    func events() async -> AsyncStream<DiscoveryEvent>
}
