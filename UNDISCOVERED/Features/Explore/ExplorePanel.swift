import SwiftUI

/// Discovery totals and the session control, floating over the map.
struct ExplorePanel: View {
    let viewModel: ExploreViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack(alignment: .top) {
                stat(viewModel.formatter.count(viewModel.stats.discoveredCells), "Discovered", "discovered")
                stat(viewModel.formatter.count(viewModel.stats.visitedCells), "Visited", "visited")
                stat(viewModel.regionText, "In view", "in-view")
            }
            if let message = viewModel.errorMessage {
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColors.warning)
            }
            sessionControl
        }
        .padding(AppSpacing.md)
        .mapSurface()
        .animation(AppMotion.standard, value: viewModel.sessionControl)
    }

    private func stat(_ value: String, _ label: String, _ identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(AppTypography.compactNumber)
                .foregroundStyle(AppColors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("stat-\(identifier)")
    }

    @ViewBuilder
    private var sessionControl: some View {
        switch viewModel.sessionControl {
        case .locationAccess(let permission):
            LocationAccessPrompt(permission: permission, onRequest: viewModel.requestLocation)
        case .startDisabled(let reason):
            startButton.disabled(true)
            Text(reason)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
        case .start:
            startButton
        case .active:
            HStack(spacing: AppSpacing.sm) {
                PrimaryButton(title: "Pause", symbolName: "pause.fill") { Task { await viewModel.pauseSession() } }
                PrimaryButton(title: "End", symbolName: "stop.fill") { Task { await viewModel.endSession() } }
            }
        case .paused:
            HStack(spacing: AppSpacing.sm) {
                PrimaryButton(title: "Resume", symbolName: "play.fill") { Task { await viewModel.resumeSession() } }
                PrimaryButton(title: "End", symbolName: "stop.fill") { Task { await viewModel.endSession() } }
            }
        }
    }

    private var startButton: some View {
        PrimaryButton(title: "Start exploring", symbolName: "figure.walk") {
            Task { await viewModel.startSession() }
        }
        .accessibilityIdentifier("start-session")
    }
}
