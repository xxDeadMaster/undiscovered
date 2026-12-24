import Foundation
import Observation

@MainActor
@Observable
final class SettingsViewModel {
    private(set) var errorMessage: String?

    private let tracking: TrackingController
    private let location: any LocationServiceProtocol

    init(tracking: TrackingController, location: any LocationServiceProtocol) {
        self.tracking = tracking
        self.location = location
    }

    var settings: TrackingSettings { tracking.settings }
    var permissionState: LocationPermissionState { location.permissionState }

    func requestLocation() { location.requestForegroundPermission() }

    func setManualSessionsEnabled(_ isEnabled: Bool) async {
        await update { $0.manualSessionEnabled = isEnabled }
    }

    func setTrackingPaused(_ isPaused: Bool) async {
        await update { $0.trackingPaused = isPaused }
    }

    private func update(_ change: (inout TrackingSettings) -> Void) async {
        do {
            try await tracking.updateSettings(change)
            errorMessage = nil
        } catch {
            errorMessage = "That setting couldn't be saved. Try again."
        }
    }
}
