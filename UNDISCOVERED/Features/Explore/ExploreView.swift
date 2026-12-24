import SwiftUI

struct ExploreView: View {
    let isSelected: Bool

    @State private var viewModel: ExploreViewModel
    @State private var panelHeight: CGFloat = 0

    init(dependencies: AppDependencies, isSelected: Bool) {
        self.isSelected = isSelected
        _viewModel = State(initialValue: ExploreViewModel(
            statistics: dependencies.statistics,
            location: dependencies.location,
            tracking: dependencies.tracking,
            formatter: dependencies.formatter
        ))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            ExplorationMapView(
                coordinator: viewModel.map,
                showsUserLocation: viewModel.permissionState.allowsForegroundLocation,
                bottomInset: panelHeight
            )
            .ignoresSafeArea(edges: .top)

            ExplorePanel(viewModel: viewModel)
                .padding(AppSpacing.sm)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { panelHeight = $0 }
        }
        .overlay(alignment: .top) { topBar }
        .task(id: isSelected) {
            if isSelected { await viewModel.load() }
        }
    }

    private var topBar: some View {
        HStack(alignment: .top) {
            TrackingStatusIndicator(state: viewModel.trackingState)
            Spacer()
            MapControls(
                map: viewModel.map,
                canRecenter: viewModel.permissionState.allowsForegroundLocation
            )
        }
        .padding(AppSpacing.sm)
    }
}
