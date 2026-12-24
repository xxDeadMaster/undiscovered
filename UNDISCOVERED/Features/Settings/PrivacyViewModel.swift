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
    @ObservationIgnored private let tracking: TrackingController

    init(dataManagement: any DataManagementRepository, tracking: TrackingController) {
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
            deletionResult = .deleted
        } catch {
            deletionResult = .failed
        }
    }
}
