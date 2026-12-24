import Foundation
import SwiftData

extension LocalStore: SettingsRepository {
    func trackingSettings() throws -> TrackingSettings {
        try fetchFirst(TrackingSettingsRecord.self)?.domain ?? .default
    }

    func saveTrackingSettings(_ settings: TrackingSettings) throws {
        try write {
            if let record = try fetchFirst(TrackingSettingsRecord.self) {
                record.update(from: settings)
            } else {
                modelContext.insert(TrackingSettingsRecord(settings))
            }
        }
    }
}

extension LocalStore: ProfileRepository {
    func profile() throws -> ExplorerProfile {
        try profileRecord().domain
    }

    func saveProfileName(_ name: String) throws {
        let record = try profileRecord()
        try write { record.name = name }
    }

    private func profileRecord() throws -> ExplorerProfileRecord {
        if let record = try fetchFirst(ExplorerProfileRecord.self) { return record }
        return try write {
            let record = ExplorerProfileRecord(name: ExplorerProfile.defaultName, createdAt: Date())
            modelContext.insert(record)
            return record
        }
    }
}

extension LocalStore: DataManagementRepository {
    func deleteAllData() throws {
        try write {
            // Deleting record by record applies the relationship rules, which batch deletion skips.
            try deleteAll(JourneyRecord.self)
            try deleteAll(LocationSampleRecord.self)
            try deleteAll(DiscoveredCellRecord.self)
            try deleteAll(VisitedPlaceRecord.self)
            try deleteAll(AchievementRecord.self)
            try deleteAll(ExplorerStatsRecord.self)
            try deleteAll(TrackingSettingsRecord.self)
            try deleteAll(ExplorerProfileRecord.self)
        }
    }

    private func deleteAll<Record: PersistentModel>(_ type: Record.Type) throws {
        for record in try modelContext.fetch(FetchDescriptor<Record>()) {
            modelContext.delete(record)
        }
    }
}
