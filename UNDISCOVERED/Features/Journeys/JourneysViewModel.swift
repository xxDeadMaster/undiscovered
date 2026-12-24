import Foundation
import Observation

@MainActor
@Observable
final class JourneysViewModel {
    private(set) var journeys: [Journey] = []
    private(set) var hasLoaded = false
    private(set) var errorMessage: String?

    let formatter: MetricFormatter
    @ObservationIgnored private let repository: any JourneyRepository

    init(repository: any JourneyRepository, formatter: MetricFormatter) {
        self.repository = repository
        self.formatter = formatter
    }

    var showsEmptyState: Bool { hasLoaded && journeys.isEmpty }

    func load() async {
        do {
            journeys = try await repository.journeys()
            errorMessage = nil
            hasLoaded = true
        } catch {
            errorMessage = "Your journeys couldn't be loaded. Open this tab again to retry."
        }
    }
}
