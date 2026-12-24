import Foundation

/// Set by the `DEVELOPER_TOOLS` build flag: on in Debug and in the separate dev app, off in production.
enum DeveloperTools {
    static var isAvailable: Bool {
        #if DEVELOPER_TOOLS
        true
        #else
        false
        #endif
    }

    #if DEVELOPER_TOOLS
    /// `-map-center 41.88,-87.62` moves the map there, so automated screenshots are repeatable.
    static var launchCenter: GeoCoordinate? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: "-map-center"), flag + 1 < arguments.count else { return nil }
        let values = arguments[flag + 1].split(separator: ",").compactMap { Double($0) }
        guard values.count == 2 else { return nil }
        return GeoCoordinate(latitude: values[0], longitude: values[1])
    }
    #endif
}
