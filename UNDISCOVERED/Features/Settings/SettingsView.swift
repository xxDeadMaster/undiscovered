import SwiftUI

struct SettingsView: View {
    @State private var viewModel: SettingsViewModel

    init(dependencies: AppDependencies) {
        _viewModel = State(initialValue: SettingsViewModel(
            tracking: dependencies.tracking,
            location: dependencies.location
        ))
    }

    var body: some View {
        SubscreenScaffold(title: "Settings", errorMessage: viewModel.errorMessage) {
            VStack(spacing: AppSpacing.sm) {
                SectionHeader(title: "Location")
                VStack(alignment: .leading, spacing: 0) {
                    ValueRow(title: "Access", value: viewModel.permissionState.statusLabel)
                    if !viewModel.permissionState.allowsForegroundLocation {
                        RowDivider()
                        LocationAccessPrompt(
                            permission: viewModel.permissionState,
                            onRequest: viewModel.requestLocation
                        )
                        .padding(AppSpacing.md)
                    }
                }
                .cardSurface()
            }

            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                SectionHeader(title: "Exploration")
                VStack(spacing: 0) {
                    toggle("Allow exploration sessions", isOn: manualSessions)
                    RowDivider()
                    toggle("Pause tracking", isOn: paused)
                    RowDivider()
                    ValueRow(title: "Automatic exploration", value: "Not available yet")
                }
                .cardSurface()
                Text("This version doesn't record sessions. Your choices are saved and will apply once recording is added.")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.textSecondary)
            }
        }
    }

    private func toggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(title, isOn: isOn)
            .font(AppTypography.body)
            .foregroundStyle(AppColors.textPrimary)
            .tint(AppColors.accent)
            .padding(.horizontal, AppSpacing.md)
            .frame(minHeight: 52)
    }

    private var manualSessions: Binding<Bool> {
        Binding(
            get: { viewModel.settings.manualSessionEnabled },
            set: { value in Task { await viewModel.setManualSessionsEnabled(value) } }
        )
    }

    private var paused: Binding<Bool> {
        Binding(
            get: { viewModel.settings.trackingPaused },
            set: { value in Task { await viewModel.setTrackingPaused(value) } }
        )
    }
}
