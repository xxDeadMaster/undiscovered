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

    init(configuration: DatabaseConfiguration) {
        self.configuration = configuration
    }

    /// A failure is shown to the user. Falling back to temporary storage would silently lose data.
    func launch() async {
        if case .ready = phase { return }
        phase = .launching
        do {
            let store = try await PersistenceController.openStore(configuration)
            let dependencies = AppDependencies.live(store: store)
            try await dependencies.tracking.loadSettings()
            await dependencies.location.refreshPermission()
            phase = .ready(dependencies)
        } catch {
            phase = .failed
        }
    }
}
