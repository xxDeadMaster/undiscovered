import Foundation

/// Core Location's authorization, mirrored so the mapping can be tested without the framework.
enum LocationAuthorization: Sendable {
    case notDetermined
    case restricted
    case denied
    case whenInUse
    case always
}

enum LocationAccuracyLevel: Equatable, Sendable {
    case precise
    case approximate
}

/// What the app may do with location right now.
enum LocationPermissionState: Equatable, Sendable {
    case notDetermined
    case whenInUse(LocationAccuracyLevel)
    case always(LocationAccuracyLevel)
    case denied
    case restricted
    /// Location Services are switched off for the whole device.
    case servicesDisabled

    static func resolve(
        authorization: LocationAuthorization,
        accuracy: LocationAccuracyLevel,
        servicesEnabled: Bool
    ) -> LocationPermissionState {
        // A device-wide switch-off is reported as "denied", so check it first to give the right advice.
        guard servicesEnabled else { return .servicesDisabled }
        switch authorization {
        case .notDetermined: return .notDetermined
        case .restricted: return .restricted
        case .denied: return .denied
        case .whenInUse: return .whenInUse(accuracy)
        case .always: return .always(accuracy)
        }
    }

    var allowsForegroundLocation: Bool {
        switch self {
        case .whenInUse, .always: true
        case .notDetermined, .denied, .restricted, .servicesDisabled: false
        }
    }

    /// For Phase 3's automatic exploration. Nothing in Phase 1 requests this.
    var allowsBackgroundLocation: Bool {
        if case .always = self { true } else { false }
    }

    var accuracy: LocationAccuracyLevel? {
        switch self {
        case .whenInUse(let accuracy), .always(let accuracy): accuracy
        default: nil
        }
    }
}
