import Foundation
import Observation

@MainActor
@Observable
final class ExploreViewModel {
    private(set) var stats = DiscoveryStatistics()
    private(set) var regionProgress: RegionProgress?
    private(set) var errorMessage: String?

    let map: MapCoordinator
    let discovery: DiscoverySource
    let formatter: MetricFormatter
    private let location: any LocationServiceProtocol
    private let tracking: TrackingController

    init(
        discovery: DiscoverySource,
        location: any LocationServiceProtocol,
        tracking: TrackingController,
        formatter: MetricFormatter,
        map: MapCoordinator? = nil
    ) {
        self.discovery = discovery
        self.location = location
        self.tracking = tracking
        self.formatter = formatter
        self.map = map ?? MapCoordinator()
    }

    var trackingState: TrackingState { tracking.state }
    var permissionState: LocationPermissionState { location.permissionState }

    /// "12 of 340" when the visible cells can be counted, otherwise just the discovered count.
    var regionText: String {
        guard let regionProgress else { return "–" }
        let discovered = formatter.count(regionProgress.discovered)
        guard let total = regionProgress.total else { return discovered }
        return "\(discovered) of \(formatter.count(total))"
    }

    /// Which session control to offer. Buttons appear only when they do something real.
    var sessionControl: SessionControl {
        switch trackingState {
        case .permissionRequired, .unavailable(.locationServicesOff), .unavailable(.locationRestricted):
            .locationAccess(permissionState)
        case .unavailable(.recordingNotImplemented):
            .startDisabled(reason: "Session recording isn't part of this version yet. Nothing is being recorded.")
        case .disabled:
            .startDisabled(reason: "Exploration sessions are turned off in Settings.")
        case .ready where !tracking.settings.manualSessionEnabled:
            .startDisabled(reason: "Exploration sessions are turned off in Settings.")
        case .paused where tracking.settings.trackingPaused:
            .startDisabled(reason: "Tracking is paused in Settings.")
        case .ready: .start
        case .tracking: .active
        case .paused: .paused
        }
    }

    /// Shows the active engine on the map and keeps the numbers current until cancelled.
    func followDiscoveries() async {
        let engine = discovery.active
        map.show(engine)
        let events = await engine.events()
        await refresh()
        for await _ in events { await refresh() }
    }

    func refresh() async {
        let engine = discovery.active
        do {
            stats = try await engine.statistics()
            if let region = map.visibleRegion { regionProgress = try await engine.progress(in: region) }
            errorMessage = nil
        } catch is CancellationError {
            return
        } catch {
            errorMessage = "Your discoveries couldn't be loaded."
        }
    }

    func requestLocation() { location.requestForegroundPermission() }

    func startSession() async { await perform { try await self.tracking.startSession() } }
    func pauseSession() async { await perform { try await self.tracking.pauseSession() } }
    func resumeSession() async { await perform { try await self.tracking.resumeSession() } }
    func endSession() async { await perform { try await self.tracking.endSession() } }

    private func perform(_ action: () async throws -> Void) async {
        do {
            try await action()
            errorMessage = nil
        } catch {
            errorMessage = "The session couldn't be updated. Try again."
        }
    }
}

enum SessionControl: Equatable {
    case locationAccess(LocationPermissionState)
    case startDisabled(reason: String)
    case start
    case active
    case paused
}
