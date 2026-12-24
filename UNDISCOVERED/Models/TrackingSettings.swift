import Foundation

struct TrackingSettings: Equatable, Sendable {
    var automaticTrackingEnabled = false
    var manualSessionEnabled = true
    var trackingPaused = false

    static let `default` = TrackingSettings()

    var allowsAnyTracking: Bool { automaticTrackingEnabled || manualSessionEnabled }
}
