import Foundation
import Observation

/// Launch lifecycle: opens the database, then hands over the dependencies.
@MainActor
@Observable
final class AppState {
    enum Phase {
        case launching
        case ready(AppDependencies)
        case failed
    }

    private(set) var phase: Phase = .launching

    @ObservationIgnored private let configuration: DatabaseConfiguration
    @ObservationIgnored private let testConfiguration: DatabaseConfiguration?

    /// `testConfiguration` holds developer-tool discoveries. Nil when those tools are not built in.
    init(configuration: DatabaseConfiguration, testConfiguration: DatabaseConfiguration? = nil) {
        self.configuration = configuration
        self.testConfiguration = testConfiguration
    }

    /// A failure is shown to the user. Falling back to temporary storage would silently lose data.
    func launch() async {
        if case .ready = phase { return }
        phase = .launching
        do {
            let store = try await PersistenceController.openStore(configuration)
            var testStore: LocalStore?
            if let testConfiguration {
                testStore = try await PersistenceController.openStore(testConfiguration)
            }
            let dependencies = AppDependencies.live(store: store, testStore: testStore)
            try await dependencies.tracking.loadSettings()
            await dependencies.location.refreshPermission()
            phase = .ready(dependencies)
        } catch {
            phase = .failed
        }
    }
}
