import SwiftUI

@main
struct UndiscoveredApp: App {
    /// UI tests start from an empty, temporary database.
    static let uiTestingArgument = "-ui-testing"

    @State private var appState = makeAppState()

    private static func makeAppState() -> AppState {
        let isUITesting = ProcessInfo.processInfo.arguments.contains(uiTestingArgument)
        return AppState(
            configuration: isUITesting ? .inMemory : .onDevice,
            testConfiguration: DeveloperTools.isAvailable ? (isUITesting ? .inMemory : .developmentTests) : nil
        )
    }

    var body: some Scene {
        WindowGroup {
            LaunchView(appState: appState)
                .preferredColorScheme(.dark)
                .tint(AppColors.accent)
        }
    }
}
