import Foundation
import SwiftData

@Model
final class VisitedPlaceRecord {
    @Attribute(.unique) var placeID: String
    var name: String
    var categoryRaw: String
    var latitude: Double
    var longitude: Double
    var firstVisitedAt: Date

    init(_ place: VisitedPlace) {
        placeID = place.id
        name = place.name
        categoryRaw = place.category.rawValue
        latitude = place.coordinate.latitude
        longitude = place.coordinate.longitude
        firstVisitedAt = place.firstVisitedAt
    }

    var domain: VisitedPlace {
        VisitedPlace(
            id: placeID,
            name: name,
            category: PlaceCategory(rawValue: categoryRaw) ?? .landmark,
            coordinate: GeoCoordinate(latitude: latitude, longitude: longitude),
            firstVisitedAt: firstVisitedAt
        )
    }
}
