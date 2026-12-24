import SwiftUI

@main
struct UndiscoveredApp: App {
    /// UI tests start from an empty, temporary database.
    static let uiTestingArgument = "-ui-testing"

    @State private var appState = AppState(
        configuration: ProcessInfo.processInfo.arguments.contains(uiTestingArgument) ? .inMemory : .onDevice
    )

    var body: some Scene {
        WindowGroup {
            LaunchView(appState: appState)
                .preferredColorScheme(.dark)
                .tint(AppColors.accent)
        }
    }
}
