import Foundation
import SwiftData

@Model
final class AchievementRecord {
    @Attribute(.unique) var achievementID: String
    var title: String
    // SwiftData reserves the name `description`.
    var details: String
    /// Nil while locked. The unlock state is derived from this, so the two cannot disagree.
    var unlockedAt: Date?

    init(_ definition: AchievementDefinition) {
        achievementID = definition.id
        title = definition.title
        details = definition.details
        unlockedAt = nil
    }

    var domain: Achievement {
        Achievement(id: achievementID, title: title, details: details, unlockedAt: unlockedAt)
    }
}
