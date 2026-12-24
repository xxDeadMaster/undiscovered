import MapKit
import XCTest
@testable import UNDISCOVERED

final class FogIndexTests: XCTestCase {
    private let grid = H3GridManager()
    private lazy var geometry = CellGeometryCache(grid: grid, countLimit: 20_000)

    private func cell(_ latitude: Double, _ longitude: Double) -> CellID {
        grid.cell(containing: GeoCoordinate(latitude: latitude, longitude: longitude), resolution: 10)!
    }

    func testOutlineIsInMapCoordinates() throws {
        let cell = cell(41.8781, -87.6298)
        let outline = try XCTUnwrap(CellGeometry(cell: cell, grid: grid))
        XCTAssertTrue(outline.bounds.contains(MKMapPoint(grid.center(of: cell).clLocation)))
        for (point, corner) in zip(outline.points, grid.boundary(of: cell)) {
            XCTAssertEqual(point.coordinate.latitude, corner.latitude, accuracy: 1e-7)
            XCTAssertEqual(point.coordinate.longitude, corner.longitude, accuracy: 1e-7)
        }
    }

    func testOutlineAcrossTheAntimeridianStaysSmall() throws {
        let crossing = grid.disk(around: cell(-16.8, 180), rings: 2).filter { cell in
            let longitudes = grid.boundary(of: cell).map(\.longitude)
            return longitudes.min()! < -179 && longitudes.max()! > 179
        }
        XCTAssertFalse(crossing.isEmpty)
        for cell in crossing {
            let outline = try XCTUnwrap(CellGeometry(cell: cell, grid: grid))
            XCTAssertLessThan(outline.bounds.width, 5_000)
        }
    }

    func testPolarCellsAreSkipped() {
        XCTAssertNil(CellGeometry(cell: cell(89.9, 0), grid: grid))
        XCTAssertNotNil(CellGeometry(cell: cell(80, 0), grid: grid))
    }

    func testGeometryIsReused() {
        let first = geometry.geometry(for: cell(1, 1))
        XCTAssertNotNil(first)
        XCTAssertTrue(first === geometry.geometry(for: cell(1, 1)))
    }

    func testOnlyNearbyCellsAreReturned() throws {
        let index = FogCellIndex(maximumDetailLevels: 4)
        let chicago = grid.disk(around: cell(41.8781, -87.6298), rings: 4)
        let paris = grid.disk(around: cell(48.8566, 2.3522), rings: 4)
        XCTAssertEqual(index.insert(chicago + paris, geometry: geometry).count, 122)
        XCTAssertEqual(index.insert(chicago, geometry: geometry).count, 0, "Repeats are not added again")
        XCTAssertEqual(index.count, 122)

        let view = try XCTUnwrap(CellGeometry(cell: chicago[0], grid: grid)).bounds.insetBy(dx: -9_000, dy: -9_000)
        XCTAssertEqual(Set(index.cells(near: view).map(\.cell)), Set(chicago))
        XCTAssertEqual(Set(index.cells(near: .world).map(\.cell)), Set(chicago + paris))
        index.removeAll()
        XCTAssertEqual(index.cells(near: .world), [])
    }

    func testOnlyCellsTouchingFogAreEdges() {
        let index = FogCellIndex(maximumDetailLevels: 4)
        let home = cell(41.8781, -87.6298)
        index.insert([home], geometry: geometry)
        XCTAssertEqual(index.cells(near: .world).map(\.isEdge), [true])
        index.insert(grid.disk(around: home, rings: 2), geometry: geometry)
        let inner = Set(index.cells(near: .world).filter { !$0.isEdge }.map(\.cell))
        XCTAssertEqual(inner, Set(grid.disk(around: home, rings: 1)))
    }

    func testDotsMergeWhenZoomedOutAndFollowNewCells() {
        let index = FogCellIndex(maximumDetailLevels: 2)
        index.insert(grid.disk(around: cell(41.8781, -87.6298), rings: 10), geometry: geometry)
        let wholeWorld = index.dots(in: .world, dotSize: 1_048_576)
        XCTAssertLessThanOrEqual(wholeWorld.count, 4, "331 cells collapse into almost nothing")
        XCTAssertGreaterThanOrEqual(wholeWorld.count, 1)
        index.insert([cell(48.8566, 2.3522)], geometry: geometry)
        XCTAssertEqual(index.dots(in: .world, dotSize: 1_048_576).count, wholeWorld.count + 1)
        // Using more levels than the limit rebuilds them and still answers correctly.
        for exponent in 8...20 { XCTAssertFalse(index.dots(in: .world, dotSize: pow(2, Double(exponent))).isEmpty) }
    }

    func testMapRectConversion() {
        let world = GeoRegion(MKMapRect.world)
        XCTAssertEqual(world.west, -180)
        XCTAssertEqual(world.east, 180)
        let west = MKMapPoint(CLLocationCoordinate2D(latitude: 10, longitude: 179))
        let width = MKMapRect.world.width / 180
        let crossing = GeoRegion(MKMapRect(x: west.x, y: west.y, width: width, height: width))
        XCTAssertTrue(crossing.crossesAntimeridian)
        XCTAssertEqual(crossing.west, 179, accuracy: 1e-6)
        XCTAssertEqual(crossing.east, -179, accuracy: 1e-6)
    }
}
