#if DEVELOPER_TOOLS
import SwiftUI

/// Creates test discoveries at the map's center. Compiled out of production builds.
struct DeveloperToolsView: View {
    @State private var viewModel: DeveloperToolsViewModel
    @Environment(\.dismiss) private var dismiss

    init(source: DiscoverySource, map: MapCoordinator) {
        _viewModel = State(initialValue: DeveloperToolsViewModel(source: source, map: map))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                header
                if let message = viewModel.errorMessage { InlineErrorView(message: message) }
                actions
                details
            }
            .padding(AppSpacing.md)
        }
        .background(AppColors.background)
        .task(id: viewModel.target) { await viewModel.refreshState() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            HStack {
                SectionHeader(title: "Developer tools")
                Button("Done") { dismiss() }
                    .accessibilityIdentifier("dev-close")
            }
            Toggle("Show test discoveries", isOn: $viewModel.showsTestData)
                .font(AppTypography.cardTitle)
                .foregroundStyle(AppColors.textPrimary)
                .tint(AppColors.warning)
                .accessibilityIdentifier("show-test-data")
            Text("Test data has its own database and never counts toward your real progress.")
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
            Picker("Resolution", selection: $viewModel.resolution) {
                ForEach(DiscoveryConfiguration.supportedResolutions, id: \.self) { resolution in
                    Text("Resolution \(resolution)").tag(resolution)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    private var actions: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: AppSpacing.xs) {
            action("Zoom to cell", "zoom") { viewModel.zoomToCell() }
            action("Discover center", "center") { await viewModel.discoverCenter() }
            action("Discover neighbors", "neighbors") { await viewModel.discoverNeighbors() }
            action("Discover region", "region") { await viewModel.discoverRegion() }
            action("Mark visited", "visited") { await viewModel.markVisited() }
            action("Add 1,000 cells", "1000") { await viewModel.fill(count: 1_000) }
            action("Add 10,000 cells", "10000") { await viewModel.fill(count: 10_000) }
            action("Reset test data", "reset", tint: AppColors.destructive) { await viewModel.reset() }
        }
        .disabled(viewModel.isWorking)
    }

    private func action(
        _ title: String,
        _ identifier: String,
        tint: Color = AppColors.accent,
        perform: @escaping @MainActor () async -> Void
    ) -> some View {
        Button { Task { await perform() } } label: {
            Text(title)
                .font(AppTypography.label)
                .foregroundStyle(tint)
                .frame(maxWidth: .infinity, minHeight: AppSize.touchTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .cardSurface()
        .accessibilityIdentifier("dev-\(identifier)")
    }

    @ViewBuilder
    private var details: some View {
        if let target = viewModel.target {
            VStack(spacing: 0) {
                ValueRow(title: "Cell", value: target.cell.description)
                RowDivider()
                ValueRow(title: "State", value: viewModel.targetState.label)
                RowDivider()
                ValueRow(title: "Center", value: target.coordinate.text)
                RowDivider()
                ValueRow(title: "Resolution", value: "\(target.resolution)")
                RowDivider()
                ValueRow(title: "Area", value: "\(Int(target.areaSquareMeters)) m²")
                RowDivider()
                ValueRow(title: "New this session", value: "\(viewModel.newThisSession)")
                ForEach(Array(target.boundary.enumerated()), id: \.offset) { corner in
                    RowDivider()
                    ValueRow(title: "Corner \(corner.offset + 1)", value: corner.element.text)
                }
            }
            .cardSurface()
        }
    }
}

private extension CellState {
    var label: String {
        switch self {
        case .undiscovered: "Undiscovered"
        case .discovered: "Discovered"
        case .visited: "Visited"
        }
    }
}

private extension GeoCoordinate {
    var text: String { String(format: "%.5f, %.5f", latitude, longitude) }
}
#endif
