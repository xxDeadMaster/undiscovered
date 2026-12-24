import SwiftUI

struct MyWorldView: View {
    let isSelected: Bool
    @State private var viewModel: MyWorldViewModel

    init(dependencies: AppDependencies, isSelected: Bool) {
        self.isSelected = isSelected
        _viewModel = State(initialValue: MyWorldViewModel(
            statistics: dependencies.statistics,
            places: dependencies.places,
            formatter: dependencies.formatter
        ))
    }

    var body: some View {
        ScreenScaffold(title: "My World", errorMessage: viewModel.errorMessage) {
            progress
            StatGrid(items: viewModel.items)
            if viewModel.showsEmptyState {
                EmptyStateView(
                    title: "The whole world is still hidden",
                    message: "Your totals start at zero and grow only from places you physically reach.",
                    symbolName: "globe.americas"
                )
            }
            if !viewModel.countries.isEmpty { countries }
        }
        .task(id: isSelected) {
            if isSelected { await viewModel.load() }
        }
    }

    private var progress: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(viewModel.worldPercent)
                .font(AppTypography.heroNumber)
                .foregroundStyle(AppColors.textPrimary)
            Text("of Earth's land discovered")
                .font(AppTypography.label)
                .foregroundStyle(AppColors.textSecondary)
            ProgressView(value: viewModel.stats.worldLandFraction)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    private var countries: some View {
        VStack(spacing: AppSpacing.sm) {
            SectionHeader(title: "Countries")
            ForEach(viewModel.countries) { country in
                HStack {
                    Text(country.name).foregroundStyle(AppColors.textPrimary)
                    Spacer()
                    Text(country.firstVisitedAt, format: .dateTime.day().month().year())
                        .foregroundStyle(AppColors.textSecondary)
                }
                .font(AppTypography.label)
                .padding(AppSpacing.md)
                .cardSurface()
            }
        }
    }
}
