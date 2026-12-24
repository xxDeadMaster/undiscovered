import Foundation
import SwiftData

extension LocalStore: JourneyRepository {
    func journeys() throws -> [Journey] {
        let descriptor = FetchDescriptor<JourneyRecord>(sortBy: [SortDescriptor(\.startDate, order: .reverse)])
        return try modelContext.fetch(descriptor).map(\.domain)
    }

    func journey(id: Journey.ID) throws -> Journey? {
        try journeyRecord(id: id)?.domain
    }

    func saveJourney(_ journey: Journey) throws {
        try write {
            if let existing = try journeyRecord(id: journey.id) {
                existing.update(from: journey)
            } else {
                modelContext.insert(JourneyRecord(journey))
            }
        }
    }

    func deleteJourney(id: Journey.ID) throws {
        try write {
            modelContext.delete(try requireJourneyRecord(id: id))
        }
    }

    func appendSamples(_ samples: [LocationSample], to id: Journey.ID) throws {
        try write {
            let journey = try requireJourneyRecord(id: id)
            for sample in samples {
                let record = LocationSampleRecord(sample)
                modelContext.insert(record)
                record.journey = journey
            }
        }
    }

    func samples(for id: Journey.ID) throws -> [LocationSample] {
        try requireJourneyRecord(id: id).samples
            .map(\.domain)
            .sorted { $0.timestamp < $1.timestamp }
    }

    func requireJourneyRecord(id: Journey.ID) throws -> JourneyRecord {
        guard let record = try journeyRecord(id: id) else {
            throw RepositoryError.journeyNotFound(id)
        }
        return record
    }

    private func journeyRecord(id: Journey.ID) throws -> JourneyRecord? {
        try fetchFirst(JourneyRecord.self, where: #Predicate<JourneyRecord> { $0.id == id })
    }
}
