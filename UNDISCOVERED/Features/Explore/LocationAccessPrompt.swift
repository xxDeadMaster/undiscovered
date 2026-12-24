import SwiftUI
import UIKit

/// Explains why location is needed before the system prompt appears, and what to do if it was refused.
struct LocationAccessPrompt: View {
    let permission: LocationPermissionState
    let onRequest: () -> Void

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            VStack(alignment: .leading, spacing: AppSpacing.xxs) {
                Text(permission.guidanceTitle)
                    .font(AppTypography.cardTitle)
                    .foregroundStyle(AppColors.textPrimary)
                Text(permission.guidanceMessage)
                    .font(AppTypography.label)
                    .foregroundStyle(AppColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            switch permission {
            case .notDetermined:
                PrimaryButton(title: "Continue", symbolName: "location.fill", action: onRequest)
                    .accessibilityIdentifier("request-location")
            case .denied:
                PrimaryButton(title: "Open Settings", symbolName: "gear", action: openSettings)
            case .restricted, .servicesDisabled, .whenInUse, .always:
                EmptyView()
            }
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}

extension LocationPermissionState {
    var statusLabel: String {
        switch self {
        case .notDetermined: "Not asked yet"
        case .whenInUse(.precise): "While using the app"
        case .whenInUse(.approximate): "While using, approximate"
        case .always(.precise): "Always"
        case .always(.approximate): "Always, approximate"
        case .denied: "Not allowed"
        case .restricted: "Restricted"
        case .servicesDisabled: "Location Services off"
        }
    }

    var guidanceTitle: String {
        switch self {
        case .notDetermined: "See where you are"
        case .denied: "Location access is off"
        case .restricted: "Location is restricted"
        case .servicesDisabled: "Location Services are off"
        case .whenInUse, .always: "Location access is on"
        }
    }

    var guidanceMessage: String {
        switch self {
        case .notDetermined:
            "UNDISCOVERED uses your location to show your position on the map while the app is open. It stays on this iPhone."
        case .denied:
            "You can still browse the map. To see your position, allow location for UNDISCOVERED in Settings."
        case .restricted:
            "Screen Time or a device profile is blocking location on this iPhone. You can still browse the map."
        case .servicesDisabled:
            "Turn them on in Settings, under Privacy & Security, then Location Services. You can still browse the map."
        case .whenInUse(.approximate), .always(.approximate):
            "Your position is approximate. Turn on Precise Location in Settings for an exact position."
        case .whenInUse, .always:
            "Your position appears on the map while the app is open."
        }
    }
}
