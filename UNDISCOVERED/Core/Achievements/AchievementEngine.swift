import Foundation

struct AchievementProgress: Identifiable, Hashable, Sendable {
    let definition: AchievementDefinition
    let currentValue: Double
    let unlockedAt: Date?

    var id: String { definition.id }
    var isUnlocked: Bool { unlockedAt != nil }
    var fraction: Double { min(max(currentValue / definition.requirement.target, 0), 1) }
}

/// Pure rules: decides what the stats have earned. Knows nothing about storage or UI.
struct AchievementEngine: Sendable {
    let definitions: [AchievementDefinition]

    init(definitions: [AchievementDefinition] = AchievementCatalog.all) {
        self.definitions = definitions
    }

    /// IDs earned by `stats` that are not unlocked yet. An unlocked achievement is never revoked.
    func newlyEarnedIDs(stats: ExplorerStats, existing: [Achievement]) -> [String] {
        let unlocked = Set(existing.filter(\.isUnlocked).map(\.id))
        return definitions
            .filter { $0.requirement.currentValue(in: stats) >= $0.requirement.target }
            .map(\.id)
            .filter { !unlocked.contains($0) }
    }

    func progress(stats: ExplorerStats, existing: [Achievement]) -> [AchievementProgress] {
        let stored = Dictionary(existing.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return definitions.map { definition in
            AchievementProgress(
                definition: definition,
                currentValue: definition.requirement.currentValue(in: stats),
                unlockedAt: stored[definition.id]?.unlockedAt
            )
        }
    }
}
