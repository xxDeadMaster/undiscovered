import Foundation
import SwiftData

@Model
final class TrackingSettingsRecord {
    var automaticTrackingEnabled: Bool
    var manualSessionEnabled: Bool
    var trackingPaused: Bool

    init(_ settings: TrackingSettings) {
        automaticTrackingEnabled = settings.automaticTrackingEnabled
        manualSessionEnabled = settings.manualSessionEnabled
        trackingPaused = settings.trackingPaused
    }

    func update(from settings: TrackingSettings) {
        automaticTrackingEnabled = settings.automaticTrackingEnabled
        manualSessionEnabled = settings.manualSessionEnabled
        trackingPaused = settings.trackingPaused
    }

    var domain: TrackingSettings {
        TrackingSettings(
            automaticTrackingEnabled: automaticTrackingEnabled,
            manualSessionEnabled: manualSessionEnabled,
            trackingPaused: trackingPaused
        )
    }
}
