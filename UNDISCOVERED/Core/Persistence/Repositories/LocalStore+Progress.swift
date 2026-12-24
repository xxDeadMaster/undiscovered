import Foundation
import SwiftData

extension LocalStore: AchievementRepository {
    func achievements() throws -> [Achievement] {
        try modelContext.fetch(FetchDescriptor<AchievementRecord>()).map(\.domain)
    }

    func registerAchievements(_ definitions: [AchievementDefinition]) throws {
        try write {
            let records = try modelContext.fetch(FetchDescriptor<AchievementRecord>())
            let existing = Dictionary(records.map { ($0.achievementID, $0) }, uniquingKeysWith: { first, _ in first })
            for definition in definitions {
                if let record = existing[definition.id] {
                    if record.title != definition.title { record.title = definition.title }
                    if record.details != definition.details { record.details = definition.details }
                } else {
                    modelContext.insert(AchievementRecord(definition))
                }
            }
        }
    }

    func unlockAchievement(id: String, at date: Date) throws {
        try write {
            guard let record = try fetchFirst(
                AchievementRecord.self,
                where: #Predicate<AchievementRecord> { $0.achievementID == id }
            ) else {
                throw RepositoryError.achievementNotFound(id)
            }
            if record.unlockedAt == nil { record.unlockedAt = date }
        }
    }
}

extension LocalStore: StatisticsRepository {
    func cachedStats() throws -> ExplorerStats {
        try fetchFirst(ExplorerStatsRecord.self)?.domain ?? .empty
    }

    @discardableResult
    func refreshStats() throws -> ExplorerStats {
        let stats = StatisticsEngine().stats(
            cells: try discoveredCells(),
            journeys: try journeys(),
            places: try visitedPlaces()
        )
        return try write {
            if let record = try fetchFirst(ExplorerStatsRecord.self) {
                if record.domain != stats { record.update(from: stats) }
            } else {
                modelContext.insert(ExplorerStatsRecord(stats))
            }
            return stats
        }
    }
}
