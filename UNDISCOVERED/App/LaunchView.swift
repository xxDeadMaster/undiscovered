import SwiftUI

struct LaunchView: View {
    let appState: AppState

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()
            switch appState.phase {
            case .launching:
                ProgressView()
                    .accessibilityLabel("Opening your map")
            case .ready(let dependencies):
                RootView(dependencies: dependencies)
                    .transition(.opacity)
            case .failed:
                LaunchFailureView { Task { await appState.launch() } }
            }
        }
        .task { await appState.launch() }
    }
}

private struct LaunchFailureView: View {
    let retry: () -> Void

    var body: some View {
        VStack(spacing: AppSpacing.lg) {
            EmptyStateView(
                title: "Your map couldn't be opened",
                message: "Nothing has been deleted. Check that your iPhone has free storage, then try again.",
                symbolName: "externaldrive.badge.exclamationmark"
            )
            PrimaryButton(title: "Try again", action: retry)
        }
        .padding(AppSpacing.md)
    }
}
