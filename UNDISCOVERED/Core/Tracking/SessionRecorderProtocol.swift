import Foundation

enum SessionRecorderAvailability: Equatable, Sendable {
    case available
    case notImplemented
}

enum SessionRecorderError: Error, Equatable {
    case notImplemented
}

/// Records an exploration session from GPS. Phase 3 supplies the real recorder, which will pass
/// validated positions to `DiscoveryEngineProtocol`.
protocol SessionRecorderProtocol: Sendable {
    var availability: SessionRecorderAvailability { get }

    func startSession() async throws -> Journey.ID
    func pauseSession(_ id: Journey.ID) async throws
    func resumeSession(_ id: Journey.ID) async throws
    func endSession(_ id: Journey.ID) async throws
}

/// States plainly that recording does not exist yet, and records nothing.
struct UnimplementedSessionRecorder: SessionRecorderProtocol {
    let availability = SessionRecorderAvailability.notImplemented

    func startSession() async throws -> Journey.ID { throw SessionRecorderError.notImplemented }
    func pauseSession(_ id: Journey.ID) async throws { throw SessionRecorderError.notImplemented }
    func resumeSession(_ id: Journey.ID) async throws { throw SessionRecorderError.notImplemented }
    func endSession(_ id: Journey.ID) async throws { throw SessionRecorderError.notImplemented }
}
