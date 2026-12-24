import CoreGraphics
import MapKit
import XCTest
@testable import UNDISCOVERED

/// Draws real fog tiles into memory and reads the pixels back.
final class FogPainterTests: XCTestCase {
    private let grid = H3GridManager()
    private let fogAlpha = 0.88

    private struct Tile {
        let rect: MKMapRect
        let size: Int
        let context: CGContext

        /// Fog opacity at a place on Earth: 0 is clear.
        func alpha(at coordinate: GeoCoordinate, worldShift: Double = 0) -> Double {
            let point = MKMapPoint(coordinate.clLocation)
            let x = Int((point.x + worldShift - rect.minX) / rect.width * Double(size))
            let y = Int((point.y - rect.minY) / rect.height * Double(size))
            precondition((0..<size).contains(x) && (0..<size).contains(y), "Outside the tile")
            let data = context.data!.assumingMemoryBound(to: UInt8.self)
            return Double(data[y * context.bytesPerRow + x * 4 + 3]) / 255
        }
    }

    private func makePainter(_ cells: [CellID], boundaries: DiscoveryConfiguration.BoundaryVisibility = .hidden) -> FogPainter {
        let index = FogCellIndex(maximumDetailLevels: 4)
        let geometry = CellGeometryCache(grid: grid, countLimit: 20_000)
        index.insert(cells, geometry: geometry)
        let cyan = CGColor(srgbRed: 0.3, green: 0.7, blue: 1, alpha: 0.5)
        return FogPainter(index: index, geometry: geometry, style: FogStyle(
            fog: CGColor(srgbRed: 0.05, green: 0.06, blue: 0.08, alpha: fogAlpha),
            edge: cyan, edgeGlow: cyan, cellLine: cyan, boundaries: boundaries, minimumHexagonPoints: 8, minimumBlockPoints: 2
        ))
    }

    private func draw(_ painter: FogPainter, _ rect: MKMapRect, size: Int = 512) -> Tile {
        let context = CGContext(
            data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        let scale = Double(size) / rect.width
        // Same orientation as MapKit: y grows downward.
        context.translateBy(x: 0, y: CGFloat(size))
        context.scaleBy(x: scale, y: -scale)
        context.translateBy(x: -rect.minX, y: -rect.minY)
        painter.draw(rect, zoomScale: scale, in: context)
        return Tile(rect: rect, size: size, context: context)
    }

    private func square(around coordinate: GeoCoordinate, width: Double) -> MKMapRect {
        let center = MKMapPoint(coordinate.clLocation)
        return MKMapRect(x: center.x - width / 2, y: center.y - width / 2, width: width, height: width)
    }

    func testFogCoversEverythingAtFirst() {
        let tile = draw(makePainter([]), .world)
        for (latitude, longitude) in [(0.0, 0.0), (60, -120), (-60, 120), (80, 179), (-80, -179)] {
            XCTAssertEqual(tile.alpha(at: .init(latitude: latitude, longitude: longitude)), fogAlpha, accuracy: 0.01)
        }
    }

    func testOpeningMatchesTheCellExactly() throws {
        let cell = try XCTUnwrap(grid.cell(containing: Fixture.chicago, resolution: 10))
        let center = grid.center(of: cell)
        // Tiles at different zoom levels and offsets must all agree about the same ground.
        for (width, offset) in [(3_000.0, 0.0), (6_000, 900), (20_000, -4_000), (60_000, 15_000)] {
            let rect = square(around: center, width: width).offsetBy(dx: offset, dy: offset / 2)
            let tile = draw(makePainter([cell]), rect)
            XCTAssertEqual(tile.alpha(at: center), 0, accuracy: 0.01, "Center at width \(width)")
            for corner in grid.boundary(of: cell) {
                func along(_ t: Double) -> GeoCoordinate {
                    GeoCoordinate(
                        latitude: center.latitude + (corner.latitude - center.latitude) * t,
                        longitude: center.longitude + (corner.longitude - center.longitude) * t
                    )
                }
                XCTAssertEqual(tile.alpha(at: along(0.75)), 0, accuracy: 0.01, "Inside at width \(width)")
                XCTAssertEqual(tile.alpha(at: along(1.35)), fogAlpha, accuracy: 0.01, "Outside at width \(width)")
            }
        }
    }

    func testNeighborsOpenWithoutSeams() throws {
        let home = try XCTUnwrap(grid.cell(containing: Fixture.chicago, resolution: 10))
        let center = grid.center(of: home)
        let painter = makePainter(grid.disk(around: home, rings: 2), boundaries: .discoveredEdge)
        let tile = draw(painter, square(around: center, width: 5_000))
        for neighbor in grid.neighbors(of: home) {
            let other = grid.center(of: neighbor)
            for step in 0...100 {
                let t = Double(step) / 100
                let point = GeoCoordinate(
                    latitude: center.latitude + (other.latitude - center.latitude) * t,
                    longitude: center.longitude + (other.longitude - center.longitude) * t
                )
                XCTAssertEqual(tile.alpha(at: point), 0, accuracy: 0.02)
            }
        }
    }

    func testAdjacentTilesAgreeAtTheirSharedEdge() throws {
        let cell = try XCTUnwrap(grid.cell(containing: Fixture.chicago, resolution: 10))
        let center = grid.center(of: cell)
        let point = MKMapPoint(center.clLocation)
        let painter = makePainter([cell])
        let left = draw(painter, MKMapRect(x: point.x - 4_000, y: point.y - 2_000, width: 4_000, height: 4_000))
        let right = draw(painter, MKMapRect(x: point.x, y: point.y - 2_000, width: 4_000, height: 4_000))
        let nudge = 0.00002
        XCTAssertEqual(left.alpha(at: .init(latitude: center.latitude, longitude: center.longitude - nudge)), 0, accuracy: 0.01)
        XCTAssertEqual(right.alpha(at: .init(latitude: center.latitude, longitude: center.longitude + nudge)), 0, accuracy: 0.01)
    }

    func testOpeningSpansTheAntimeridian() throws {
        let cell = try XCTUnwrap(grid.disk(
            around: grid.cell(containing: .init(latitude: -16.8, longitude: 180), resolution: 10)!, rings: 2
        ).first { cell in
            let longitudes = grid.boundary(of: cell).map(\.longitude)
            return longitudes.filter { $0 > 0 }.count >= 2 && longitudes.filter { $0 < 0 }.count >= 2
        })
        let latitude = grid.center(of: cell).latitude
        let y = MKMapPoint(CLLocationCoordinate2D(latitude: latitude, longitude: 0)).y
        let painter = makePainter([cell])
        let world = MKMapRect.world.width
        let east = draw(painter, MKMapRect(x: world - 4_000, y: y - 2_000, width: 4_000, height: 4_000))
        let west = draw(painter, MKMapRect(x: 0, y: y - 2_000, width: 4_000, height: 4_000))
        XCTAssertEqual(east.alpha(at: .init(latitude: latitude, longitude: 179.99998)), 0, accuracy: 0.01)
        XCTAssertEqual(west.alpha(at: .init(latitude: latitude, longitude: -179.99998)), 0, accuracy: 0.01)
        XCTAssertEqual(west.alpha(at: .init(latitude: latitude, longitude: -179.996)), fogAlpha, accuracy: 0.01)
    }

    func testDiscoveriesStayVisibleWhenZoomedOut() throws {
        let cell = try XCTUnwrap(grid.cell(containing: Fixture.chicago, resolution: 10))
        let painter = makePainter(grid.disk(around: cell, rings: 20))
        let tile = draw(painter, square(around: Fixture.chicago, width: 8_388_608))
        XCTAssertLessThan(tile.alpha(at: Fixture.chicago), 0.05)
        XCTAssertEqual(tile.alpha(at: .init(latitude: 41.8781, longitude: -90)), fogAlpha, accuracy: 0.01)
    }

    func testLargeAreasHaveNoSpecksOfFogAtAnyZoom() throws {
        let home = try XCTUnwrap(grid.cell(containing: Fixture.chicago, resolution: 10))
        let painter = makePainter(grid.disk(around: home, rings: 58), boundaries: .discoveredEdge)
        // From hexagons, through squares, to merged dots.
        for width in [8_192.0, 40_000, 65_536, 131_072, 262_144, 524_288, 1_048_576] {
            let tile = draw(painter, square(around: Fixture.chicago, width: width))
            let reach = min(width / 2, 50_000) * 0.9
            for step in 0..<400 {
                let offset = (x: Double(step % 20) / 19 * 2 - 1, y: Double(step / 20) / 19 * 2 - 1)
                let center = MKMapPoint(Fixture.chicago.clLocation)
                let point = MKMapPoint(x: center.x + offset.x * reach * 0.7, y: center.y + offset.y * reach * 0.7)
                XCTAssertEqual(tile.alpha(at: GeoCoordinate(point.coordinate)), 0, accuracy: 0.05, "Width \(width)")
            }
        }
    }

    func testDrawingSpeedWithLargeHistories() throws {
        let home = try XCTUnwrap(grid.cell(containing: Fixture.chicago, resolution: 10))
        for (count, rings) in [(100, 6), (1_000, 19), (10_000, 58), (100_000, 183)] {
            let cells = Array(grid.disk(around: home, rings: rings).prefix(count))
            let start = Date()
            let painter = makePainter(cells, boundaries: .discoveredEdge)
            let loaded = Date()
            _ = draw(painter, square(around: Fixture.chicago, width: 8_192))
            let street = Date()
            _ = draw(painter, square(around: Fixture.chicago, width: 131_072))
            let city = Date()
            _ = draw(painter, square(around: Fixture.chicago, width: 65_536))
            let district = Date()
            _ = draw(painter, .world)
            let world = Date()
            func ms(_ from: Date, _ to: Date) -> String { String(format: "%.1f", to.timeIntervalSince(from) * 1_000) }
            print("PERF fog \(count) cells: load \(ms(start, loaded)) ms, street tile \(ms(loaded, street)) ms, "
                + "city tile \(ms(street, city)) ms, first world tile \(ms(district, world)) ms, "
                + "densest hexagon tile \(ms(city, district)) ms")
            XCTAssertEqual(painter.index.count, count)
            // Generous ceilings: they catch a design that stops scaling, not a slow test machine.
            XCTAssertLessThan(street.timeIntervalSince(loaded), 0.5)
            XCTAssertLessThan(city.timeIntervalSince(street), 0.5)
            XCTAssertLessThan(district.timeIntervalSince(city), 1)
        }
    }
}
