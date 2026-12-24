import SwiftUI

struct ExploreView: View {
    let isSelected: Bool

    @State private var viewModel: ExploreViewModel
    @State private var panelHeight: CGFloat = 0

    init(dependencies: AppDependencies, isSelected: Bool) {
        self.isSelected = isSelected
        _viewModel = State(initialValue: ExploreViewModel(
            discovery: dependencies.discovery,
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
        // Restarts when the developer tools switch between real and test data.
        .task(id: viewModel.discovery.showsTestData) { await viewModel.followDiscoveries() }
        .task(id: viewModel.map.visibleRegion) { await viewModel.refresh() }
        .modifier(DeveloperToolsAccess(viewModel: viewModel, isSelected: isSelected))
    }

    private var topBar: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                TrackingStatusIndicator(state: viewModel.trackingState)
                if viewModel.discovery.showsTestData { TestDataBadge() }
            }
            Spacer()
            MapControls(
                map: viewModel.map,
                canRecenter: viewModel.permissionState.allowsForegroundLocation
            )
        }
        .padding(AppSpacing.sm)
    }
}

/// Makes sure test discoveries can never be mistaken for real ones.
private struct TestDataBadge: View {
    var body: some View {
        Label("Test data", systemImage: "hammer.fill")
            .font(AppTypography.label)
            .foregroundStyle(AppColors.warning)
            .padding(.horizontal, AppSpacing.sm)
            .frame(minHeight: AppSize.touchTarget)
            .mapSurface(radius: AppRadius.control)
            .accessibilityIdentifier("test-data-badge")
    }
}
