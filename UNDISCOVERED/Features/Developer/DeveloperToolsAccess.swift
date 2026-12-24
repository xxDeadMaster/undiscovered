import SwiftUI

/// Adds the developer tools button and sheet to Explore. Changes nothing in production builds.
struct DeveloperToolsAccess: ViewModifier {
    let viewModel: ExploreViewModel
    let isSelected: Bool

    #if DEVELOPER_TOOLS
    @State private var isPresented = false
    @State private var target: TargetCellLayer?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .topTrailing) {
                // Sits left of the map controls.
                Button { isPresented = true } label: {
                    Image(systemName: "hammer")
                        .foregroundStyle(AppColors.warning)
                        .frame(width: AppSize.touchTarget, height: AppSize.touchTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .mapSurface(radius: AppRadius.control)
                .padding(.top, AppSpacing.sm)
                .padding(.trailing, AppSpacing.sm + AppSize.touchTarget + AppSpacing.xs)
                .accessibilityLabel("Developer tools")
                .accessibilityIdentifier("developer-tools")
            }
            .sheet(isPresented: $isPresented) {
                DeveloperToolsView(source: viewModel.discovery, map: viewModel.map)
                    .presentationDetents([.height(300), .large])
                    .presentationBackgroundInteraction(.enabled(upThrough: .height(300)))
                    .preferredColorScheme(.dark)
            }
            .onAppear {
                guard target == nil else { return }
                let layer = TargetCellLayer(grid: viewModel.discovery.real.grid)
                viewModel.map.attach(layer)
                target = layer
                if let center = DeveloperTools.launchCenter {
                    viewModel.map.move(to: center, distanceMeters: 2_500, animated: false)
                }
            }
            .onChange(of: isPresented) { _, _ in updateTarget() }
            .onChange(of: viewModel.map.center) { _, _ in updateTarget() }
            .onChange(of: isSelected) { _, selected in
                if !selected { isPresented = false }
            }
    }

    private func updateTarget() {
        let grid = viewModel.discovery.real.grid
        let resolution = DiscoveryConfiguration.standard.cells.resolution
        let cell = viewModel.map.center.flatMap { grid.cell(containing: $0, resolution: resolution) }
        target?.show(isPresented ? cell : nil)
    }
    #else
    func body(content: Content) -> some View { content }
    #endif
}
