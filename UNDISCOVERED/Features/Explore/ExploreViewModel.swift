import Foundation
import Observation

@MainActor
@Observable
final class ExploreViewModel {
    private(set) var stats: ExplorerStats = .empty
    private(set) var errorMessage: String?

    let map: MapCoordinator
    let formatter: MetricFormatter
    @ObservationIgnored private let statistics: any StatisticsRepository
    private let location: any LocationServiceProtocol
    private let tracking: TrackingController

    init(
        statistics: any StatisticsRepository,
        location: any LocationServiceProtocol,
        tracking: TrackingController,
        formatter: MetricFormatter,
        map: MapCoordinator? = nil
    ) {
        self.statistics = statistics
        self.location = location
        self.tracking = tracking
        self.formatter = formatter
        self.map = map ?? MapCoordinator()
    }

    var trackingState: TrackingState { tracking.state }
    var permissionState: LocationPermissionState { location.permissionState }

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

    func load() async {
        do {
            stats = try await statistics.refreshStats()
            errorMessage = nil
        } catch {
            errorMessage = "Your totals couldn't be loaded."
        }
    }

    func requestLocation() { location.requestForegroundPermission() }

    func startSession() async { await perform { try await self.tracking.startSession() } }
    func pauseSession() async { await perform { try await self.tracking.pauseSession() } }
    func resumeSession() async { await perform { try await self.tracking.resumeSession() } }
    func endSession() async {
        await perform { try await self.tracking.endSession() }
        if errorMessage == nil { await load() }
    }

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
