import Foundation

enum PlaceCategory: String, Codable, CaseIterable, Sendable {
    case neighborhood
    case city
    case region
    case country
    case landmark
}

/// A named place the user has visited.
struct VisitedPlace: Identifiable, Hashable, Sendable {
    /// Stable key that separates same-named places, for example `city:US-IL:Springfield`.
    let id: String
    var name: String
    var category: PlaceCategory
    var coordinate: GeoCoordinate
    var firstVisitedAt: Date
}
