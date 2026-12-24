import MapKit

/// A cell's outline in map points, which is the coordinate space MapKit draws overlays in.
final class CellGeometry: Sendable {
    let cell: CellID
    let points: [MKMapPoint]
    let bounds: MKMapRect
    let neighbors: [CellID]

    /// Web maps cannot show the poles. Cells beyond this latitude have no usable outline.
    static let maximumLatitude = 85.0

    init?(cell: CellID, grid: any GeographicGrid) {
        let center = grid.center(of: cell)
        guard abs(center.latitude) < Self.maximumLatitude else { return nil }
        let centerX = MKMapPoint(center.clLocation).x
        let worldWidth = MKMapRect.world.width

        // A cell on the 180° meridian has corners at both ends of the map. Move every corner to
        // the center's side so the outline stays small instead of stretching across the world.
        let points = grid.boundary(of: cell).map { coordinate -> MKMapPoint in
            var point = MKMapPoint(coordinate.clLocation)
            if point.x - centerX > worldWidth / 2 { point.x -= worldWidth }
            if centerX - point.x > worldWidth / 2 { point.x += worldWidth }
            return point
        }
        guard points.count > 2 else { return nil }

        self.cell = cell
        self.points = points
        neighbors = grid.neighbors(of: cell)
        bounds = points.reduce(MKMapRect.null) { $0.union(MKMapRect(origin: $1, size: MKMapSize())) }
    }
}

extension GeoCoordinate {
    var clLocation: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    init(_ location: CLLocationCoordinate2D) {
        self.init(latitude: location.latitude, longitude: location.longitude)
    }
}

/// Reuses outlines between tiles and redraws. Safe to call from MapKit's drawing threads.
final class CellGeometryCache: @unchecked Sendable {
    private let grid: any GeographicGrid
    // NSCache is thread-safe and gives memory back when the system asks for it.
    private let cache = NSCache<NSNumber, CellGeometry>()

    init(grid: any GeographicGrid, countLimit: Int) {
        self.grid = grid
        cache.countLimit = countLimit
    }

    func geometry(for cell: CellID) -> CellGeometry? {
        let key = NSNumber(value: cell.rawValue)
        if let cached = cache.object(forKey: key) { return cached }
        guard let geometry = CellGeometry(cell: cell, grid: grid) else { return nil }
        cache.setObject(geometry, forKey: key)
        return geometry
    }
}
