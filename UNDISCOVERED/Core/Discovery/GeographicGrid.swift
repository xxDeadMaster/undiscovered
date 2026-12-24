import Foundation

enum CellContainment: Sendable {
    /// Cells whose center is inside. Never counts a cell twice across touching regions.
    case center
    /// Every cell that touches the region.
    case overlapping
}

/// Divides the Earth into stable cells.
protocol GeographicGrid: Sendable {
    func cell(containing coordinate: GeoCoordinate, resolution: Int) -> CellID?
    func resolution(of cell: CellID) -> Int
    func center(of cell: CellID) -> GeoCoordinate
    /// Corners in counterclockwise order.
    func boundary(of cell: CellID) -> [GeoCoordinate]
    func areaSquareMeters(of cell: CellID) -> Double
    /// The coarser cell that contains this one.
    func parent(of cell: CellID, resolution: Int) -> CellID?
    /// The cell and every cell within `rings` steps of it.
    func disk(around cell: CellID, rings: Int) -> [CellID]
    /// Every cell a route passes through, in travel order, without repeats.
    func cells(along route: [GeoCoordinate], resolution: Int) -> [CellID]
    /// Nil when the region holds more than roughly `limit` cells.
    func cells(in region: GeoRegion, resolution: Int, containment: CellContainment, limit: Int) -> [CellID]?
}

extension GeographicGrid {
    func neighbors(of cell: CellID) -> [CellID] {
        disk(around: cell, rings: 1).filter { $0 != cell }
    }
}
