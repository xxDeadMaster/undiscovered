import Foundation
import SwiftData

@Model
final class JourneyRecord {
    @Attribute(.unique) var id: UUID
    var startDate: Date
    var endDate: Date?
    var distanceMeters: Double
    var duration: Double
    var statusRaw: String
    var startPlaceName: String?
    var endPlaceName: String?

    /// The route belongs to the journey and is deleted with it.
    @Relationship(deleteRule: .cascade, inverse: \LocationSampleRecord.journey)
    var samples: [LocationSampleRecord] = []

    /// Discoveries are permanent: deleting a journey keeps its cells.
    @Relationship(deleteRule: .nullify, inverse: \DiscoveredCellRecord.discoveredDuring)
    var discoveredCells: [DiscoveredCellRecord] = []

    init(_ journey: Journey) {
        id = journey.id
        startDate = journey.startDate
        endDate = journey.endDate
        distanceMeters = journey.distanceMeters
        duration = journey.duration
        statusRaw = journey.status.rawValue
        startPlaceName = journey.startPlaceName
        endPlaceName = journey.endPlaceName
    }

    func update(from journey: Journey) {
        startDate = journey.startDate
        endDate = journey.endDate
        distanceMeters = journey.distanceMeters
        duration = journey.duration
        statusRaw = journey.status.rawValue
        startPlaceName = journey.startPlaceName
        endPlaceName = journey.endPlaceName
    }

    var domain: Journey {
        Journey(
            id: id,
            startDate: startDate,
            endDate: endDate,
            distanceMeters: distanceMeters,
            duration: duration,
            status: JourneyStatus(rawValue: statusRaw) ?? .completed,
            startPlaceName: startPlaceName,
            endPlaceName: endPlaceName,
            newCellCount: discoveredCells.count
        )
    }
}
