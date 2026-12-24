import Foundation

/// A latitude/longitude box. When `west` is greater than `east`, it crosses the 180° meridian.
struct GeoRegion: Hashable, Sendable {
    let south: Double
    let north: Double
    let west: Double
    let east: Double

    static let earthRadiusMeters = 6_371_007.180918475

    var crossesAntimeridian: Bool { west > east }

    var longitudeSpan: Double { crossesAntimeridian ? east - west + 360 : east - west }

    func contains(_ coordinate: GeoCoordinate) -> Bool {
        guard (south...north).contains(coordinate.latitude) else { return false }
        return crossesAntimeridian
            ? coordinate.longitude >= west || coordinate.longitude <= east
            : (west...east).contains(coordinate.longitude)
    }

    /// Area of the box on the sphere.
    var areaSquareMeters: Double {
        let radius = Self.earthRadiusMeters
        let height = sin(north * .pi / 180) - sin(south * .pi / 180)
        return radius * radius * height * longitudeSpan * .pi / 180
    }

    /// The same area as boxes that never cross 180° and are at most 90° wide.
    var simpleBoxes: [GeoRegion] {
        let halves = crossesAntimeridian ? [(west, 180.0), (-180.0, east)] : [(west, east)]
        return halves.flatMap { start, end -> [GeoRegion] in
            let count = max(1, Int(((end - start) / 90).rounded(.up)))
            let width = (end - start) / Double(count)
            return (0..<count).map { index in
                GeoRegion(
                    south: south, north: north,
                    west: start + Double(index) * width,
                    east: start + Double(index + 1) * width
                )
            }
        }
    }
}
