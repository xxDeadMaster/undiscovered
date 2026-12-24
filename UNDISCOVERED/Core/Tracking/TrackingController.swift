import Foundation
import Observation

enum TrackingError: Error, Equatable {
    case invalidTransition(from: TrackingState)
}

/// Owns session state. Every change goes through the recorder first, so `tracking` always means
/// a recorder accepted the session.
@MainActor
@Observable
final class TrackingController {
    private(set) var session: SessionPhase = .idle
    private(set) var settings: TrackingSettings = .default

    @ObservationIgnored private let location: any LocationServiceProtocol
    @ObservationIgnored private let recorder: any SessionRecorderProtocol
    @ObservationIgnored private let settingsRepository: any SettingsRepository

    init(
        location: any LocationServiceProtocol,
        recorder: any SessionRecorderProtocol,
        settingsRepository: any SettingsRepository
    ) {
        self.location = location
        self.recorder = recorder
        self.settingsRepository = settingsRepository
    }

    var state: TrackingState {
        .resolve(
            permission: location.permissionState,
            recorder: recorder.availability,
            settings: settings,
            session: session
        )
    }

    func loadSettings() async throws {
        settings = try await settingsRepository.trackingSettings()
    }

    /// Applies new settings only after they are stored.
    func updateSettings(_ change: (inout TrackingSettings) -> Void) async throws {
        var updated = settings
        change(&updated)
        try await settingsRepository.saveTrackingSettings(updated)
        settings = updated
    }

    func startSession() async throws {
        guard state == .ready, settings.manualSessionEnabled else {
            throw TrackingError.invalidTransition(from: state)
        }
        session = .active(try await recorder.startSession())
    }

    func pauseSession() async throws {
        guard case .active(let id) = session else { throw TrackingError.invalidTransition(from: state) }
        try await recorder.pauseSession(id)
        session = .paused(id)
    }

    func resumeSession() async throws {
        guard case .paused(let id) = session else { throw TrackingError.invalidTransition(from: state) }
        try await recorder.resumeSession(id)
        session = .active(id)
    }

    func endSession() async throws {
        switch session {
        case .idle:
            throw TrackingError.invalidTransition(from: state)
        case .active(let id), .paused(let id):
            try await recorder.endSession(id)
            session = .idle
        }
    }
}
