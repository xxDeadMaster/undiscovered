import Foundation

/// Location permission, as the rest of the app sees it.
@MainActor
protocol LocationServiceProtocol: AnyObject {
    var permissionState: LocationPermissionState { get }

    /// Re-reads permission, for example after returning from Settings.
    func refreshPermission() async

    /// Shows the system "While Using the App" prompt. Does nothing once the user has decided.
    func requestForegroundPermission()
}

/// Phase 3 seam: a stream of real GPS readings for the discovery engine.
/// Phase 1 deliberately ships no conforming type.
protocol LocationSampleProviding: Sendable {
    func samples() -> AsyncStream<LocationSample>
}

/// Phase 3 seam: the separate, later upgrade to background access.
@MainActor
protocol BackgroundLocationAuthorizing: LocationServiceProtocol {
    func requestBackgroundPermission()
}
