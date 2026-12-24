import Foundation
import SwiftData

extension LocalStore: DiscoveryRepository {
    func discoveredCells() throws -> [DiscoveredCell] {
        let descriptor = FetchDescriptor<DiscoveredCellRecord>(sortBy: [SortDescriptor(\.firstDiscoveredAt)])
        return try modelContext.fetch(descriptor).compactMap(\.domain)
    }

    func discoveredCellCount() throws -> Int {
        try modelContext.fetchCount(FetchDescriptor<DiscoveredCellRecord>())
    }

    func isDiscovered(_ id: CellID) throws -> Bool {
        try cellRecord(id: id) != nil
    }

    @discardableResult
    func discover(_ discoveries: [CellDiscovery]) throws -> [CellID] {
        try write {
            var journeys: [Journey.ID: JourneyRecord] = [:]
            for id in Set(discoveries.compactMap(\.journeyID)) {
                journeys[id] = try requireJourneyRecord(id: id)
            }

            var known = try storedCellIDs(among: discoveries.map(\.cellID.description))
            var added: [CellID] = []
            for discovery in discoveries where known.insert(discovery.cellID.description).inserted {
                // Insert before linking: SwiftData relationships need both records in the context.
                let record = DiscoveredCellRecord(discovery)
                modelContext.insert(record)
                if let journeyID = discovery.journeyID { record.discoveredDuring = journeys[journeyID] }
                added.append(discovery.cellID)
            }
            return added
        }
    }

    func markVisited(_ id: CellID, at date: Date) throws {
        try write {
            guard let record = try cellRecord(id: id) else { throw RepositoryError.cellNotFound(id) }
            // Visits can be reported late and out of order, so the date only moves forward.
            record.lastVisitedAt = record.visitCount == 0 ? date : max(record.lastVisitedAt, date)
            record.visitCount += 1
        }
    }

    private func cellRecord(id: CellID) throws -> DiscoveredCellRecord? {
        let text = id.description
        return try fetchFirst(DiscoveredCellRecord.self, where: #Predicate<DiscoveredCellRecord> { $0.cellID == text })
    }

    /// Looks IDs up in chunks, because a database query accepts a limited number of values.
    private func storedCellIDs(among ids: [String]) throws -> Set<String> {
        var stored = Set<String>()
        for start in stride(from: 0, to: ids.count, by: 500) {
            let chunk = Array(ids[start..<min(start + 500, ids.count)])
            let descriptor = FetchDescriptor<DiscoveredCellRecord>(
                predicate: #Predicate<DiscoveredCellRecord> { chunk.contains($0.cellID) }
            )
            stored.formUnion(try modelContext.fetch(descriptor).map(\.cellID))
        }
        return stored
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
