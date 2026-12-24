import Observation

enum AppTab: String, CaseIterable, Identifiable, Sendable {
    case explore
    case myWorld
    case journeys
    case achievements
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .explore: "Explore"
        case .myWorld: "My World"
        case .journeys: "Journeys"
        case .achievements: "Achievements"
        case .profile: "Profile"
        }
    }

    var symbolName: String {
        switch self {
        case .explore: "map"
        case .myWorld: "globe.americas"
        case .journeys: "point.topleft.down.curvedto.point.bottomright.up"
        case .achievements: "trophy"
        case .profile: "person"
        }
    }

    var selectedSymbolName: String {
        switch self {
        case .explore: "map.fill"
        case .myWorld: "globe.americas.fill"
        case .journeys: "point.topleft.down.curvedto.point.bottomright.up.fill"
        case .achievements: "trophy.fill"
        case .profile: "person.fill"
        }
    }
}

enum ProfileRoute: Hashable, Sendable {
    case settings
    case privacy
}

/// Owns navigation: the selected tab, which tabs are loaded, and the profile stack.
@MainActor
@Observable
final class AppCoordinator {
    private(set) var selectedTab: AppTab = .explore
    /// Tabs are created on first visit and then kept, which preserves scroll and map position.
    private(set) var loadedTabs: Set<AppTab> = [.explore]
    var profilePath: [ProfileRoute] = []

    func select(_ tab: AppTab) {
        // Tapping the current tab returns to its first screen, as in Apple's apps.
        if tab == selectedTab, tab == .profile { profilePath = [] }
        loadedTabs.insert(tab)
        selectedTab = tab
    }

    func openProfile(_ route: ProfileRoute) {
        select(.profile)
        profilePath = [route]
    }
}
