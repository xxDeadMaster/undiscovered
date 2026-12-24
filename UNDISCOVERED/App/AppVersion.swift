import Foundation

struct AppVersion: Equatable, Sendable {
    let version: String
    let build: String

    var displayText: String { "\(version) (\(build))" }

    static var current: AppVersion {
        let info = Bundle.main.infoDictionary
        return AppVersion(
            version: info?["CFBundleShortVersionString"] as? String ?? "Unknown",
            build: info?["CFBundleVersion"] as? String ?? "Unknown"
        )
    }
}
