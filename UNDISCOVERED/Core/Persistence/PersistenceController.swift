import Foundation
import SwiftData

enum PersistenceController {
    static func makeContainer(_ configuration: DatabaseConfiguration) throws -> ModelContainer {
        // A fresh install has no Application Support folder. SwiftData recovers by itself, but only
        // after logging a page of errors.
        try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        let schema = Schema(versionedSchema: SchemaV1.self)
        return try ModelContainer(
            for: schema,
            migrationPlan: DatabaseMigrationPlan.self,
            configurations: [configuration.modelConfiguration(for: schema)]
        )
    }

    /// Opens the database off the main thread. A model actor works on the thread that created
    /// it, so creating the store here also keeps its later work off the main thread.
    static func openStore(_ configuration: DatabaseConfiguration) async throws -> LocalStore {
        try await Task.detached(priority: .userInitiated) {
            LocalStore(modelContainer: try makeContainer(configuration))
        }.value
    }
}
