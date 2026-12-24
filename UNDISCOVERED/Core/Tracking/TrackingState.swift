import Foundation

enum SessionPhase: Equatable, Sendable {
    case idle
    case active(Journey.ID)
    case paused(Journey.ID)
}

enum TrackingState: Equatable, Sendable {
    enum UnavailableReason: Equatable, Sendable {
        case locationServicesOff
        case locationRestricted
        case recordingNotImplemented
    }

    /// The user turned every kind of tracking off.
    case disabled
    case permissionRequired
    case unavailable(UnavailableReason)
    case ready
    case tracking
    case paused

    /// The one place tracking status is decided, so the UI can never disagree with reality.
    static func resolve(
        permission: LocationPermissionState,
        recorder: SessionRecorderAvailability,
        settings: TrackingSettings,
        session: SessionPhase
    ) -> TrackingState {
        guard settings.allowsAnyTracking else { return .disabled }

        switch permission {
        case .servicesDisabled: return .unavailable(.locationServicesOff)
        case .restricted: return .unavailable(.locationRestricted)
        case .notDetermined, .denied: return .permissionRequired
        case .whenInUse, .always: break
        }

        guard recorder == .available else { return .unavailable(.recordingNotImplemented) }
        if settings.trackingPaused { return .paused }

        switch session {
        case .idle: return .ready
        case .active: return .tracking
        case .paused: return .paused
        }
    }
}
