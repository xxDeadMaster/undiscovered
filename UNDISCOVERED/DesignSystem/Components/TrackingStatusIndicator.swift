import SwiftUI

struct TrackingStatusIndicator: View {
    let state: TrackingState

    var body: some View {
        HStack(spacing: AppSpacing.xs) {
            Image(systemName: state.symbolName)
                .foregroundStyle(state.tint)
            Text(state.title)
                .foregroundStyle(AppColors.textPrimary)
        }
        .font(AppTypography.label)
        .padding(.horizontal, AppSpacing.sm)
        .frame(minHeight: AppSize.touchTarget)
        .mapSurface(radius: AppRadius.control)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tracking status: \(state.title)")
        .accessibilityIdentifier("tracking-status")
    }
}

/// Wording and color for each state. The state itself stays free of UI.
extension TrackingState {
    var title: String {
        switch self {
        case .disabled: "Tracking off"
        case .permissionRequired: "Location needed"
        case .unavailable(.locationServicesOff): "Location Services off"
        case .unavailable(.locationRestricted): "Location restricted"
        case .unavailable(.recordingNotImplemented): "Not recording"
        case .ready: "Ready"
        case .tracking: "Exploring"
        case .paused: "Paused"
        }
    }

    var symbolName: String {
        switch self {
        case .disabled, .unavailable: "location.slash.fill"
        case .permissionRequired: "location.fill.viewfinder"
        case .ready: "location.fill"
        case .tracking: "record.circle"
        case .paused: "pause.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .disabled, .unavailable: AppColors.textSecondary
        case .permissionRequired, .paused: AppColors.warning
        case .ready: AppColors.accent
        case .tracking: AppColors.success
        }
    }
}
