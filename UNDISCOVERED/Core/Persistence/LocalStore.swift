import Foundation
import SwiftData

/// The only type that touches SwiftData. Being an actor, it runs every read and write one at a
/// time, so two visits to the same cell can never race into a duplicate.
///
/// Each repository protocol is implemented in its own `LocalStore+…` file.
@ModelActor
actor LocalStore {
    func fetchFirst<Record: PersistentModel>(
        _ type: Record.Type,
        where predicate: Predicate<Record>? = nil
    ) throws -> Record? {
        var descriptor = FetchDescriptor<Record>(predicate: predicate)
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    /// Runs a change and saves it. If anything fails, the change is undone completely.
    func write<Result>(_ change: () throws -> Result) throws -> Result {
        do {
            let result = try change()
            try modelContext.save()
            return result
        } catch {
            modelContext.rollback()
            throw error
        }
    }
}
