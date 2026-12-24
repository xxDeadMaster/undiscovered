import Foundation
import SwiftData

@Model
final class DiscoveredCellRecord {
    /// Unique, so the database itself rejects duplicate cells.
    @Attribute(.unique) var cellID: String
    var firstDiscoveredAt: Date
    var lastVisitedAt: Date
    var discoveryTypeRaw: String
    var visitCount: Int
    var areaSquareMeters: Double
    /// The journey during which the cell was first discovered.
    var discoveredDuring: JourneyRecord?

    init(_ visit: CellVisit) {
        cellID = visit.cellID
        firstDiscoveredAt = visit.date
        lastVisitedAt = visit.date
        discoveryTypeRaw = visit.discoveryType.rawValue
        visitCount = 1
        areaSquareMeters = visit.areaSquareMeters
    }

    var domain: DiscoveredCell {
        DiscoveredCell(
            id: cellID,
            firstDiscoveredAt: firstDiscoveredAt,
            lastVisitedAt: lastVisitedAt,
            discoveryType: DiscoveryType(rawValue: discoveryTypeRaw) ?? .manualSession,
            visitCount: visitCount,
            areaSquareMeters: areaSquareMeters
        )
    }
}
