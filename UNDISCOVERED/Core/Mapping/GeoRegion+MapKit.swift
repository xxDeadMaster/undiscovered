import MapKit

extension GeoRegion {
    /// The region shown by a map rectangle, which may extend past the 180° meridian.
    init(_ rect: MKMapRect) {
        let world = MKMapRect.world
        func latitude(_ y: Double) -> Double {
            MKMapPoint(x: 0, y: min(max(y, world.minY), world.maxY)).coordinate.latitude
        }
        func longitude(_ x: Double) -> Double {
            (x / world.width * 360 - 180).wrappedLongitude
        }
        let showsWholeWorld = rect.width >= world.width
        self.init(
            south: latitude(rect.maxY),
            north: latitude(rect.minY),
            west: showsWholeWorld ? -180 : longitude(rect.minX),
            east: showsWholeWorld ? 180 : longitude(rect.maxX)
        )
    }
}

private extension Double {
    var wrappedLongitude: Double {
        guard !(-180...180).contains(self) else { return self }
        let shifted = (self + 180).truncatingRemainder(dividingBy: 360)
        return (shifted < 0 ? shifted + 360 : shifted) - 180
    }
}
