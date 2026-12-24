import SwiftUI

struct RootView: View {
    let dependencies: AppDependencies

    @State private var coordinator = AppCoordinator()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                ForEach(AppTab.allCases) { tab in
                    if coordinator.loadedTabs.contains(tab) {
                        let isSelected = tab == coordinator.selectedTab
                        screen(for: tab, isSelected: isSelected)
                            .opacity(isSelected ? 1 : 0)
                            .allowsHitTesting(isSelected)
                            .accessibilityHidden(!isSelected)
                            .zIndex(isSelected ? 1 : 0)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            AppTabBar(selection: coordinator.selectedTab, onSelect: coordinator.select)
        }
        .background(AppColors.background)
        .animation(AppMotion.standard, value: coordinator.selectedTab)
        .environment(coordinator)
        .onChange(of: scenePhase) { _, phase in
            // Permission may have been changed in the Settings app.
            guard phase == .active else { return }
            Task { await dependencies.location.refreshPermission() }
        }
    }

    @ViewBuilder
    private func screen(for tab: AppTab, isSelected: Bool) -> some View {
        switch tab {
        case .explore: ExploreView(dependencies: dependencies, isSelected: isSelected)
        case .myWorld: MyWorldView(dependencies: dependencies, isSelected: isSelected)
        case .journeys: JourneysView(dependencies: dependencies, isSelected: isSelected)
        case .achievements: AchievementsView(dependencies: dependencies, isSelected: isSelected)
        case .profile: ProfileView(dependencies: dependencies, isSelected: isSelected)
        }
    }
}
