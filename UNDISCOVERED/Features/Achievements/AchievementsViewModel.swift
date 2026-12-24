import Foundation
import Observation

@MainActor
@Observable
final class AchievementsViewModel {
    private(set) var achievements: [AchievementProgress] = []
    private(set) var errorMessage: String?

    private let formatter: MetricFormatter
    @ObservationIgnored private let service: AchievementService

    init(service: AchievementService, formatter: MetricFormatter) {
        self.service = service
        self.formatter = formatter
    }

    var unlockedCount: Int { achievements.filter(\.isUnlocked).count }
    var summary: String { "\(unlockedCount) of \(achievements.count) unlocked" }

    func progressText(for item: AchievementProgress) -> String {
        let target = item.definition.requirement.target
        let current = min(item.currentValue, target)
        switch item.definition.requirement {
        case .distanceMeters:
            return "\(formatter.distance(meters: current)) of \(formatter.distance(meters: target))"
        case .cells, .neighborhoods, .countries:
            return "\(formatter.count(Int(current))) of \(formatter.count(Int(target)))"
        }
    }

    func load() async {
        do {
            achievements = try await service.evaluate()
            errorMessage = nil
        } catch {
            errorMessage = "Your achievements couldn't be loaded. Open this tab again to retry."
        }
    }
}
