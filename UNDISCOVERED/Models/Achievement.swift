import Foundation

enum AchievementRequirement: Hashable, Sendable {
    case cells(Int)
    case neighborhoods(Int)
    case distanceMeters(Double)
    case countries(Int)

    var target: Double {
        switch self {
        case .cells(let count), .neighborhoods(let count), .countries(let count): Double(count)
        case .distanceMeters(let meters): meters
        }
    }

    func currentValue(in stats: ExplorerStats) -> Double {
        switch self {
        case .cells: Double(stats.discoveredCells)
        case .neighborhoods: Double(stats.neighborhoods)
        case .distanceMeters: stats.distanceMeters
        case .countries: Double(stats.countries)
        }
    }
}

/// The rules and wording of an achievement. Shipped with the app, never edited by users.
struct AchievementDefinition: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let details: String
    let symbolName: String
    let requirement: AchievementRequirement
}

/// Persisted unlock state of an achievement.
struct Achievement: Identifiable, Hashable, Sendable {
    let id: String
    var title: String
    var details: String
    var unlockedAt: Date?

    var isUnlocked: Bool { unlockedAt != nil }
}
