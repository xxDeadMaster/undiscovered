import Foundation

/// `GeographicGrid` built on Uber's H3 library (see Vendor/H3 and docs/H3.md).
/// The only file that calls H3.
struct H3GridManager: GeographicGrid {
    func cell(containing coordinate: GeoCoordinate, resolution: Int) -> CellID? {
        guard coordinate.latitude.isFinite, coordinate.longitude.isFinite,
              (-90...90).contains(coordinate.latitude) else { return nil }
        var point = LatLng(coordinate)
        var index: H3Index = 0
        guard latLngToCell(&point, Int32(resolution), &index) == 0 else { return nil }
        return CellID(rawValue: index)
    }

    func resolution(of cell: CellID) -> Int {
        Int(getResolution(cell.rawValue))
    }

    func center(of cell: CellID) -> GeoCoordinate {
        var point = LatLng()
        guard cellToLatLng(cell.rawValue, &point) == 0 else { return GeoCoordinate(latitude: 0, longitude: 0) }
        return GeoCoordinate(point)
    }

    func boundary(of cell: CellID) -> [GeoCoordinate] {
        var boundary = CellBoundary()
        guard isValidCell(cell.rawValue) != 0, cellToBoundary(cell.rawValue, &boundary) == 0 else { return [] }
        let count = Int(boundary.numVerts)
        return withUnsafeBytes(of: &boundary.verts) { bytes in
            bytes.bindMemory(to: LatLng.self).prefix(count).map(GeoCoordinate.init)
        }
    }

    func areaSquareMeters(of cell: CellID) -> Double {
        var area = 0.0
        guard isValidCell(cell.rawValue) != 0, cellAreaM2(cell.rawValue, &area) == 0 else { return 0 }
        return area
    }

    func parent(of cell: CellID, resolution: Int) -> CellID? {
        var parent: H3Index = 0
        guard cellToParent(cell.rawValue, Int32(resolution), &parent) == 0 else { return nil }
        return CellID(rawValue: parent)
    }

    func disk(around cell: CellID, rings: Int) -> [CellID] {
        var size: Int64 = 0
        guard maxGridDiskSize(Int32(rings), &size) == 0 else { return [] }
        return collect(capacity: Int(size)) { gridDisk(cell.rawValue, Int32(rings), $0) }
    }

    func cells(along route: [GeoCoordinate], resolution: Int) -> [CellID] {
        var seen = Set<CellID>()
        var result: [CellID] = []
        func add(_ cell: CellID?) {
            if let cell, seen.insert(cell).inserted { result.append(cell) }
        }

        // Cells are convex, so if both ends of a segment share a cell, so does everything between.
        // Otherwise split the segment until the crossing point is known to within a meter.
        func visit(_ start: Vector, _ startCell: CellID?, _ end: Vector, _ endCell: CellID?) {
            guard startCell != endCell, start.distanceMeters(to: end) > 1 else { return add(endCell) }
            let middle = start.midpoint(to: end)
            let middleCell = cell(containing: middle.coordinate, resolution: resolution)
            visit(start, startCell, middle, middleCell)
            visit(middle, middleCell, end, endCell)
        }

        var previous: (point: Vector, cell: CellID?)?
        for coordinate in route {
            guard let current = cell(containing: coordinate, resolution: resolution) else { continue }
            let point = Vector(coordinate)
            if let previous {
                visit(previous.point, previous.cell, point, current)
            } else {
                add(current)
            }
            previous = (point, current)
        }
        return result
    }

    func cells(
        in region: GeoRegion,
        resolution: Int,
        containment: CellContainment,
        limit: Int
    ) -> [CellID]? {
        var averageArea = 0.0
        guard getHexagonAreaAvgM2(Int32(resolution), &averageArea) == 0,
              region.areaSquareMeters / averageArea <= Double(limit) else { return nil }

        let mode = containment == .center ? CONTAINMENT_CENTER : CONTAINMENT_OVERLAPPING
        var found = Set<CellID>()
        for box in region.simpleBoxes {
            var corners = [
                LatLng(GeoCoordinate(latitude: box.south, longitude: box.west)),
                LatLng(GeoCoordinate(latitude: box.south, longitude: box.east)),
                LatLng(GeoCoordinate(latitude: box.north, longitude: box.east)),
                LatLng(GeoCoordinate(latitude: box.north, longitude: box.west)),
            ]
            let cells = corners.withUnsafeMutableBufferPointer { buffer -> [CellID] in
                var polygon = GeoPolygon(
                    geoloop: GeoLoop(numVerts: Int32(buffer.count), verts: buffer.baseAddress),
                    numHoles: 0,
                    holes: nil
                )
                let flags = UInt32(mode.rawValue)
                var size: Int64 = 0
                guard maxPolygonToCellsSizeExperimental(&polygon, Int32(resolution), flags, &size) == 0 else {
                    return []
                }
                return collect(capacity: Int(size)) {
                    polygonToCellsExperimental(&polygon, Int32(resolution), flags, size, $0)
                }
            }
            found.formUnion(cells)
        }
        return Array(found)
    }

    /// Runs an H3 call that fills a buffer. H3 leaves unused slots as zero.
    private func collect(capacity: Int, _ fill: (UnsafeMutablePointer<H3Index>?) -> H3Error) -> [CellID] {
        guard capacity > 0 else { return [] }
        var buffer = [H3Index](repeating: 0, count: capacity)
        guard buffer.withUnsafeMutableBufferPointer({ fill($0.baseAddress) }) == 0 else { return [] }
        return buffer.lazy.filter { $0 != 0 }.map(CellID.init(rawValue:))
    }
}

private extension LatLng {
    init(_ coordinate: GeoCoordinate) {
        self.init(lat: coordinate.latitude * .pi / 180, lng: coordinate.longitude * .pi / 180)
    }
}

private extension GeoCoordinate {
    init(_ point: LatLng) {
        self.init(latitude: point.lat * 180 / .pi, longitude: point.lng * 180 / .pi)
    }
}

/// A point on the unit sphere. Midpoints follow the shortest path, including across 180°.
private struct Vector {
    let x, y, z: Double

    init(x: Double, y: Double, z: Double) {
        let length = (x * x + y * y + z * z).squareRoot()
        self.x = x / length
        self.y = y / length
        self.z = z / length
    }

    init(_ coordinate: GeoCoordinate) {
        let latitude = coordinate.latitude * .pi / 180
        let longitude = coordinate.longitude * .pi / 180
        self.init(x: cos(latitude) * cos(longitude), y: cos(latitude) * sin(longitude), z: sin(latitude))
    }

    var coordinate: GeoCoordinate {
        GeoCoordinate(
            latitude: atan2(z, (x * x + y * y).squareRoot()) * 180 / .pi,
            longitude: atan2(y, x) * 180 / .pi
        )
    }

    func midpoint(to other: Vector) -> Vector {
        // Exactly opposite points have no single shortest path; nudge to pick one.
        let sum = (x: x + other.x, y: y + other.y, z: z + other.z)
        if abs(sum.x) + abs(sum.y) + abs(sum.z) < 1e-12 {
            return abs(z) < 0.9 ? Vector(x: -y, y: x, z: 0) : Vector(x: 1, y: 0, z: 0)
        }
        return Vector(x: sum.x, y: sum.y, z: sum.z)
    }

    func distanceMeters(to other: Vector) -> Double {
        let (dx, dy, dz) = (x - other.x, y - other.y, z - other.z)
        let chord = (dx * dx + dy * dy + dz * dz).squareRoot()
        return 2 * asin(min(chord / 2, 1)) * GeoRegion.earthRadiusMeters
    }
}
