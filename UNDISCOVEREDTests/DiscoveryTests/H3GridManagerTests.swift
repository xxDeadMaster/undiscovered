import XCTest
@testable import UNDISCOVERED

final class H3GridManagerTests: XCTestCase {
    private let grid = H3GridManager()

    private func cell(_ latitude: Double, _ longitude: Double, _ resolution: Int = 10) throws -> CellID {
        try XCTUnwrap(grid.cell(
            containing: GeoCoordinate(latitude: latitude, longitude: longitude), resolution: resolution
        ))
    }

    func testKnownCells() throws {
        // The example in H3's own documentation.
        XCTAssertEqual(try cell(37.3615593, -122.0553238, 5).description, "85283473fffffff")
        // Produced by H3 4.6.0's C API directly.
        XCTAssertEqual(try cell(41.8781, -87.6298, 9).description, "892664c1a8fffff")
        XCTAssertEqual(try cell(41.8781, -87.6298, 10).description, "8a2664c1a8c7fff")
    }

    func testIDsSurviveTextStorage() throws {
        let original = try cell(-33.8568, 151.2153)
        XCTAssertEqual(CellID(original.description), original)
        XCTAssertNil(CellID("not a cell"))
    }

    func testInvalidCoordinatesHaveNoCell() {
        XCTAssertNil(grid.cell(containing: GeoCoordinate(latitude: .nan, longitude: 0), resolution: 10))
        XCTAssertNil(grid.cell(containing: GeoCoordinate(latitude: 91, longitude: 0), resolution: 10))
        XCTAssertNil(grid.cell(containing: Fixture.chicago, resolution: 99))
    }

    func testBoundarySurroundsTheCenter() throws {
        let cell = try cell(41.8781, -87.6298)
        let boundary = grid.boundary(of: cell)
        let center = grid.center(of: cell)
        XCTAssertEqual(boundary.count, 6)
        XCTAssertLessThan(boundary.map(\.latitude).min()!, center.latitude)
        XCTAssertGreaterThan(boundary.map(\.latitude).max()!, center.latitude)
        XCTAssertLessThan(boundary.map(\.longitude).min()!, center.longitude)
        XCTAssertGreaterThan(boundary.map(\.longitude).max()!, center.longitude)
        XCTAssertEqual(grid.cell(containing: center, resolution: 10), cell)
        XCTAssertEqual(grid.boundary(of: CellID(rawValue: 1)), [])
    }

    func testNeighborsAndDisks() throws {
        let cell = try cell(41.8781, -87.6298)
        let neighbors = grid.neighbors(of: cell)
        XCTAssertEqual(Set(neighbors).count, 6)
        XCTAssertFalse(neighbors.contains(cell))
        for neighbor in neighbors { XCTAssertTrue(grid.neighbors(of: neighbor).contains(cell)) }
        XCTAssertEqual(Set(grid.disk(around: cell, rings: 4)).count, 61)
    }

    func testResolutionsAndAreas() throws {
        let fine = try cell(41.8781, -87.6298, 10)
        let coarse = try cell(41.8781, -87.6298, 9)
        XCTAssertEqual(grid.resolution(of: fine), 10)
        XCTAssertEqual(grid.resolution(of: coarse), 9)
        XCTAssertEqual(grid.parent(of: fine, resolution: 9), coarse)
        XCTAssertEqual(grid.areaSquareMeters(of: fine), 15_174, accuracy: 1)
        XCTAssertEqual(grid.areaSquareMeters(of: coarse), 106_221, accuracy: 1)
    }

    func testRouteIsConnectedAndMissesNothing() throws {
        let start = Fixture.chicago
        let end = GeoCoordinate(latitude: 41.8981, longitude: -87.6098)
        let route = grid.cells(along: [start, end], resolution: 10)
        XCTAssertEqual(route.first, grid.cell(containing: start, resolution: 10))
        XCTAssertEqual(route.last, grid.cell(containing: end, resolution: 10))
        XCTAssertEqual(Set(route).count, route.count)
        for (cell, next) in zip(route, route.dropFirst()) {
            XCTAssertTrue(grid.neighbors(of: cell).contains(next), "The route has a gap")
        }
        // Compare with a dense walk. Over 3 km a straight line in degrees stays within 1 m of the route.
        let cells = Set(route)
        let missed = (0...3_000).filter { step in
            let t = Double(step) / 3_000
            let point = GeoCoordinate(
                latitude: start.latitude + (end.latitude - start.latitude) * t,
                longitude: start.longitude + (end.longitude - start.longitude) * t
            )
            return !cells.contains(grid.cell(containing: point, resolution: 10)!)
        }
        XCTAssertLessThanOrEqual(missed.count, 15, "Only points grazing a cell edge may differ")
    }

    func testRouteEdgeCases() throws {
        XCTAssertEqual(grid.cells(along: [], resolution: 10), [])
        XCTAssertEqual(grid.cells(along: [Fixture.chicago, Fixture.chicago], resolution: 10).count, 1)
        // A 2 km hop across 180° must not travel around the world.
        let crossing = grid.cells(along: [
            GeoCoordinate(latitude: -16.8, longitude: 179.99),
            GeoCoordinate(latitude: -16.8, longitude: -179.99),
        ], resolution: 10)
        XCTAssertLessThan(crossing.count, 40)
        XCTAssertGreaterThan(crossing.count, 10)
    }

    func testCellsInRegion() throws {
        let region = GeoRegion(south: 41.87, north: 41.89, west: -87.64, east: -87.61)
        let centers = try XCTUnwrap(grid.cells(in: region, resolution: 10, containment: .center, limit: 6_000))
        let overlapping = try XCTUnwrap(grid.cells(in: region, resolution: 10, containment: .overlapping, limit: 6_000))
        XCTAssertTrue(centers.allSatisfy { region.contains(grid.center(of: $0)) })
        XCTAssertTrue(Set(centers).isSubset(of: overlapping))
        XCTAssertEqual(Double(centers.count), region.areaSquareMeters / 15_174, accuracy: 15)
        XCTAssertTrue(overlapping.contains(try cell(41.8781, -87.6298)))
        XCTAssertNil(
            grid.cells(in: GeoRegion(south: 40, north: 50, west: -90, east: -80), resolution: 10, containment: .center, limit: 6_000),
            "Large regions are refused, not enumerated"
        )
    }

    func testRegionAcrossTheAntimeridian() throws {
        let region = GeoRegion(south: -16.81, north: -16.79, west: 179.99, east: -179.99)
        XCTAssertTrue(region.crossesAntimeridian)
        XCTAssertEqual(region.longitudeSpan, 0.02, accuracy: 1e-9)
        let cells = try XCTUnwrap(grid.cells(in: region, resolution: 10, containment: .center, limit: 6_000))
        XCTAssertEqual(Double(cells.count), region.areaSquareMeters / 15_000, accuracy: 60)
        XCTAssertTrue(cells.contains { grid.center(of: $0).longitude > 179 })
        XCTAssertTrue(cells.contains { grid.center(of: $0).longitude < -179 })
    }
}
