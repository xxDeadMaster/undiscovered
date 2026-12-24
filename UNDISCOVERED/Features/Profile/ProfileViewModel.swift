import Foundation
import Observation

@MainActor
@Observable
final class ProfileViewModel {
    private(set) var profile: ExplorerProfile?
    private(set) var stats: ExplorerStats = .empty
    private(set) var achievements: [AchievementProgress] = []
    private(set) var errorMessage: String?

    @ObservationIgnored private let repository: any ProfileRepository
    @ObservationIgnored private let statistics: any StatisticsRepository
    @ObservationIgnored private let achievementService: AchievementService
    private let formatter: MetricFormatter

    init(
        repository: any ProfileRepository,
        statistics: any StatisticsRepository,
        achievementService: AchievementService,
        formatter: MetricFormatter
    ) {
        self.repository = repository
        self.statistics = statistics
        self.achievementService = achievementService
        self.formatter = formatter
    }

    var name: String { profile?.name ?? ExplorerProfile.defaultName }
    var achievementSummary: String {
        "\(achievements.filter(\.isUnlocked).count) of \(achievements.count) unlocked"
    }

    var items: [StatGrid.Item] {
        [
            .init(title: "Cells discovered", value: formatter.count(stats.discoveredCells), symbolName: "hexagon"),
            .init(title: "Cell visits", value: formatter.count(stats.visits), symbolName: "arrow.triangle.2.circlepath"),
            .init(
                title: "Distance traveled",
                value: formatter.distance(meters: stats.distanceMeters),
                symbolName: "figure.walk"
            ),
            .init(title: "Journeys", value: formatter.count(stats.journeys), symbolName: "flag"),
        ]
    }

    func load() async {
        do {
            profile = try await repository.profile()
            achievements = try await achievementService.evaluate()
            stats = try await statistics.cachedStats()
            errorMessage = nil
        } catch {
            errorMessage = "Your profile couldn't be loaded. Open this tab again to retry."
        }
    }

    /// Blank names are ignored and the current name stays.
    func rename(to input: String) async {
        guard let name = ExplorerProfile.sanitizedName(input) else { return }
        do {
            try await repository.saveProfileName(name)
            profile = try await repository.profile()
            errorMessage = nil
        } catch {
            errorMessage = "Your name couldn't be saved. Try again."
        }
    }
}
