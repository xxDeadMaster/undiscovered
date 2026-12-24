import Foundation
import SwiftData

/// Version 1 of the database. To change a stored model later, freeze these definitions,
/// add `SchemaV2`, and add a stage to `DatabaseMigrationPlan`.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [
            DiscoveredCellRecord.self,
            JourneyRecord.self,
            LocationSampleRecord.self,
            VisitedPlaceRecord.self,
            AchievementRecord.self,
            ExplorerStatsRecord.self,
            TrackingSettingsRecord.self,
            ExplorerProfileRecord.self,
        ]
    }
}

enum DatabaseMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

enum DatabaseConfiguration: Sendable {
    /// The app's permanent on-device database.
    case onDevice
    /// Developer-tool discoveries, in a file of their own. Real data never touches it.
    case developmentTests
    /// A database file at a specific place, for tests that reopen it.
    case file(URL)
    /// Discarded when released. For tests only.
    case inMemory

    func modelConfiguration(for schema: Schema) -> ModelConfiguration {
        switch self {
        case .onDevice:
            ModelConfiguration("Undiscovered", schema: schema, cloudKitDatabase: .none)
        case .developmentTests:
            ModelConfiguration("UndiscoveredDevelopmentTests", schema: schema, cloudKitDatabase: .none)
        case .file(let url):
            ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        case .inMemory:
            ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        }
    }
}
