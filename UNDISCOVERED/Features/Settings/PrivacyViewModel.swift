import Foundation
import Observation

@MainActor
@Observable
final class PrivacyViewModel {
    enum DeletionResult: Equatable {
        case deleted
        case failed
    }

    private(set) var deletionResult: DeletionResult?
    private(set) var isDeleting = false

    @ObservationIgnored private let dataManagement: any DataManagementRepository
    @ObservationIgnored private let discovery: any DiscoveryEngineProtocol
    @ObservationIgnored private let tracking: TrackingController

    init(
        dataManagement: any DataManagementRepository,
        discovery: any DiscoveryEngineProtocol,
        tracking: TrackingController
    ) {
        self.discovery = discovery
        self.dataManagement = dataManagement
        self.tracking = tracking
    }

    func deleteAllData() async {
        guard !isDeleting else { return }
        isDeleting = true
        defer { isDeleting = false }
        do {
            // A running session would keep writing to the journey being deleted.
            if tracking.session != .idle { try await tracking.endSession() }
            try await dataManagement.deleteAllData()
            try await tracking.loadSettings()
            // The map keeps discoveries in memory, so tell it they are gone.
            try await discovery.reload()
            deletionResult = .deleted
        } catch {
            deletionResult = .failed
        }
    }
}
