import Foundation
import SwiftData

@Model
final class DiscoveredCellRecord {
    /// Unique, so the database itself rejects duplicate cells.
    /// Holds the H3 index in hexadecimal.
    @Attribute(.unique) var cellID: String
    var firstDiscoveredAt: Date
    /// Holds the discovery date until the first visit. Only meaningful when `visitCount` is above 0.
    var lastVisitedAt: Date
    var discoveryTypeRaw: String
    /// Zero means discovered but not physically visited.
    var visitCount: Int
    var areaSquareMeters: Double
    /// The journey during which the cell was first discovered.
    var discoveredDuring: JourneyRecord?

    init(_ discovery: CellDiscovery) {
        cellID = discovery.cellID.description
        firstDiscoveredAt = discovery.date
        lastVisitedAt = discovery.date
        discoveryTypeRaw = discovery.discoveryType.rawValue
        visitCount = 0
        areaSquareMeters = discovery.areaSquareMeters
    }

    /// Nil if the stored ID is not a valid index, which would mean a damaged record.
    var domain: DiscoveredCell? {
        guard let id = CellID(cellID) else { return nil }
        return DiscoveredCell(
            id: id,
            firstDiscoveredAt: firstDiscoveredAt,
            lastVisitedAt: visitCount > 0 ? lastVisitedAt : nil,
            discoveryType: DiscoveryType(rawValue: discoveryTypeRaw) ?? .manualSession,
            visitCount: visitCount,
            areaSquareMeters: areaSquareMeters
        )
    }
}
