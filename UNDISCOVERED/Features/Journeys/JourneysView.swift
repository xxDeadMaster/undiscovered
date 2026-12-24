import SwiftUI

struct JourneysView: View {
    let isSelected: Bool
    @State private var viewModel: JourneysViewModel

    init(dependencies: AppDependencies, isSelected: Bool) {
        self.isSelected = isSelected
        _viewModel = State(initialValue: JourneysViewModel(
            repository: dependencies.journeys,
            formatter: dependencies.formatter
        ))
    }

    var body: some View {
        ScreenScaffold(title: "Journeys", errorMessage: viewModel.errorMessage) {
            if viewModel.showsEmptyState {
                EmptyStateView(
                    title: "No journeys yet",
                    message: "Each exploration you record will appear here with its distance, time and new ground covered.",
                    symbolName: "point.topleft.down.curvedto.point.bottomright.up"
                )
            }
            LazyVStack(spacing: AppSpacing.sm) {
                ForEach(viewModel.journeys) { journey in
                    JourneyCard(journey: journey, formatter: viewModel.formatter)
                }
            }
        }
        .task(id: isSelected) {
            if isSelected { await viewModel.load() }
        }
    }
}
