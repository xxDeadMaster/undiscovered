import CoreLocation
import Observation

/// Core Location wrapper. Phase 1 handles permission only and never starts location updates.
@MainActor
@Observable
final class LocationManager: NSObject, LocationServiceProtocol {
    private(set) var permissionState: LocationPermissionState = .notDetermined

    @ObservationIgnored private let manager = CLLocationManager()

    override init() {
        super.init()
        // Core Location calls back with the current authorization as soon as the delegate is set.
        manager.delegate = self
    }

    func refreshPermission() async {
        // Apple warns that this check can block, so it runs off the main thread.
        let servicesEnabled = await Task.detached { CLLocationManager.locationServicesEnabled() }.value
        permissionState = .resolve(
            authorization: LocationAuthorization(manager.authorizationStatus),
            accuracy: manager.accuracyAuthorization == .fullAccuracy ? .precise : .approximate,
            servicesEnabled: servicesEnabled
        )
    }

    func requestForegroundPermission() {
        guard manager.authorizationStatus == .notDetermined else { return }
        manager.requestWhenInUseAuthorization()
    }
}

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in await self.refreshPermission() }
    }
}

extension LocationAuthorization {
    init(_ status: CLAuthorizationStatus) {
        switch status {
        case .notDetermined: self = .notDetermined
        case .restricted: self = .restricted
        case .denied: self = .denied
        case .authorizedWhenInUse: self = .whenInUse
        case .authorizedAlways: self = .always
        @unknown default: self = .denied
        }
    }
}
