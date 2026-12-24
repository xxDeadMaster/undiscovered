import Foundation
import SwiftData

extension LocalStore: DiscoveryRepository {
    func discoveredCells() throws -> [DiscoveredCell] {
        let descriptor = FetchDescriptor<DiscoveredCellRecord>(sortBy: [SortDescriptor(\.firstDiscoveredAt)])
        return try modelContext.fetch(descriptor).map(\.domain)
    }

    func discoveredCellCount() throws -> Int {
        try modelContext.fetchCount(FetchDescriptor<DiscoveredCellRecord>())
    }

    func isDiscovered(_ id: CellID) throws -> Bool {
        try cellRecord(id: id) != nil
    }

    @discardableResult
    func recordVisit(_ visit: CellVisit) throws -> CellVisitOutcome {
        try write {
            if let existing = try cellRecord(id: visit.cellID) {
                existing.visitCount += 1
                // Readings can arrive late, so dates only ever widen.
                existing.firstDiscoveredAt = min(existing.firstDiscoveredAt, visit.date)
                existing.lastVisitedAt = max(existing.lastVisitedAt, visit.date)
                return .revisited
            }

            var journey: JourneyRecord?
            if let journeyID = visit.journeyID {
                journey = try requireJourneyRecord(id: journeyID)
            }
            // Insert before linking: SwiftData relationships need both records in the context.
            let record = DiscoveredCellRecord(visit)
            modelContext.insert(record)
            record.discoveredDuring = journey
            return .newlyDiscovered
        }
    }

    private func cellRecord(id: CellID) throws -> DiscoveredCellRecord? {
        try fetchFirst(DiscoveredCellRecord.self, where: #Predicate<DiscoveredCellRecord> { $0.cellID == id })
    }
}

extension LocalStore: PlaceRepository {
    func visitedPlaces() throws -> [VisitedPlace] {
        let descriptor = FetchDescriptor<VisitedPlaceRecord>(sortBy: [SortDescriptor(\.firstVisitedAt)])
        return try modelContext.fetch(descriptor).map(\.domain)
    }

    func recordPlace(_ place: VisitedPlace) throws {
        let id = place.id
        try write {
            if let existing = try fetchFirst(VisitedPlaceRecord.self, where: #Predicate<VisitedPlaceRecord> { $0.placeID == id }) {
                existing.firstVisitedAt = min(existing.firstVisitedAt, place.firstVisitedAt)
            } else {
                modelContext.insert(VisitedPlaceRecord(place))
            }
        }
    }
}
