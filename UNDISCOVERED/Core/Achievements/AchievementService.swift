import Foundation

/// Connects the achievement rules to storage.
struct AchievementService: Sendable {
    private let achievements: any AchievementRepository
    private let statistics: any StatisticsRepository
    private let engine: AchievementEngine
    private let now: @Sendable () -> Date

    init(
        achievements: any AchievementRepository,
        statistics: any StatisticsRepository,
        engine: AchievementEngine = AchievementEngine(),
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.achievements = achievements
        self.statistics = statistics
        self.engine = engine
        self.now = now
    }

    /// Unlocks anything the stored data has earned, then returns every achievement's progress.
    func evaluate() async throws -> [AchievementProgress] {
        try await achievements.registerAchievements(engine.definitions)
        let stats = try await statistics.refreshStats()
        let existing = try await achievements.achievements()

        for id in engine.newlyEarnedIDs(stats: stats, existing: existing) {
            try await achievements.unlockAchievement(id: id, at: now())
        }
        return engine.progress(stats: stats, existing: try await achievements.achievements())
    }
}
