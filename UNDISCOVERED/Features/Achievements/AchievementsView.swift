import SwiftUI

struct AchievementsView: View {
    let isSelected: Bool
    @State private var viewModel: AchievementsViewModel

    init(dependencies: AppDependencies, isSelected: Bool) {
        self.isSelected = isSelected
        _viewModel = State(initialValue: AchievementsViewModel(
            service: dependencies.achievements,
            formatter: dependencies.formatter
        ))
    }

    var body: some View {
        ScreenScaffold(title: "Achievements", errorMessage: viewModel.errorMessage) {
            if !viewModel.achievements.isEmpty {
                Text(viewModel.summary)
                    .font(AppTypography.label)
                    .foregroundStyle(AppColors.textSecondary)
                    .accessibilityIdentifier("achievement-summary")
            }
            LazyVStack(spacing: AppSpacing.sm) {
                ForEach(viewModel.achievements) { item in
                    AchievementRow(item: item, progressText: viewModel.progressText(for: item))
                }
            }
        }
        .task(id: isSelected) {
            if isSelected { await viewModel.load() }
        }
    }
}
