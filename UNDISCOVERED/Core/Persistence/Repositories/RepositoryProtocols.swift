import Foundation

// Features depend on these protocols, never on SwiftData. A later cloud-synced store can
// conform to the same protocols, or wrap the local store, without changes above this layer.

protocol DiscoveryRepository: Sendable {
    func discoveredCells() async throws -> [DiscoveredCell]
    func discoveredCellCount() async throws -> Int
    func isDiscovered(_ id: CellID) async throws -> Bool
    /// Stores a batch in one transaction and returns the cells that were not stored before.
    /// If anything fails, none of the batch is kept.
    @discardableResult
    func discover(_ discoveries: [CellDiscovery]) async throws -> [CellID]
    /// Counts a physical visit to a stored cell.
    func markVisited(_ id: CellID, at date: Date) async throws
}

protocol JourneyRepository: Sendable {
    /// Newest first.
    func journeys() async throws -> [Journey]
    func journey(id: Journey.ID) async throws -> Journey?
    /// Inserts the journey, or updates the one with the same ID.
    func saveJourney(_ journey: Journey) async throws
    func deleteJourney(id: Journey.ID) async throws
    func appendSamples(_ samples: [LocationSample], to id: Journey.ID) async throws
    /// The journey's route, oldest reading first.
    func samples(for id: Journey.ID) async throws -> [LocationSample]
}

protocol PlaceRepository: Sendable {
    func visitedPlaces() async throws -> [VisitedPlace]
    /// Keeps the earliest visit when the place is already known.
    func recordPlace(_ place: VisitedPlace) async throws
}

protocol AchievementRepository: Sendable {
    func achievements() async throws -> [Achievement]
    /// Adds missing achievements as locked and refreshes wording. Leaves unlock dates alone.
    func registerAchievements(_ definitions: [AchievementDefinition]) async throws
    /// Records the first unlock. Later calls keep the original date.
    func unlockAchievement(id: String, at date: Date) async throws
}

protocol StatisticsRepository: Sendable {
    /// The totals saved by the last refresh.
    func cachedStats() async throws -> ExplorerStats
    /// Recalculates totals from stored records and saves them.
    @discardableResult
    func refreshStats() async throws -> ExplorerStats
}

protocol SettingsRepository: Sendable {
    func trackingSettings() async throws -> TrackingSettings
    func saveTrackingSettings(_ settings: TrackingSettings) async throws
}

protocol ProfileRepository: Sendable {
    func profile() async throws -> ExplorerProfile
    func saveProfileName(_ name: String) async throws
}

protocol DataManagementRepository: Sendable {
    /// Permanently deletes everything the app has stored on this device.
    func deleteAllData() async throws
}

enum RepositoryError: Error, Equatable {
    case journeyNotFound(Journey.ID)
    case cellNotFound(CellID)
    case achievementNotFound(String)
}
