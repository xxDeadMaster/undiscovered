import Foundation
import SwiftData

@Model
final class LocationSampleRecord {
    var latitude: Double
    var longitude: Double
    var horizontalAccuracy: Double
    var timestamp: Date
    var journey: JourneyRecord?

    init(_ sample: LocationSample) {
        latitude = sample.coordinate.latitude
        longitude = sample.coordinate.longitude
        horizontalAccuracy = sample.horizontalAccuracy
        timestamp = sample.timestamp
    }

    var domain: LocationSample {
        LocationSample(
            coordinate: GeoCoordinate(latitude: latitude, longitude: longitude),
            horizontalAccuracy: horizontalAccuracy,
            timestamp: timestamp
        )
    }
}
