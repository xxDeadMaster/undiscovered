import XCTest
@testable import UNDISCOVERED

@MainActor
final class TrackingTests: XCTestCase {
    private let allowed = LocationPermissionState.whenInUse(.precise)

    private func makeController(
        permission: LocationPermissionState = .whenInUse(.precise),
        recorder: any SessionRecorderProtocol = MockSessionRecorder(),
        repository: MockRepository = MockRepository()
    ) -> TrackingController {
        TrackingController(
            location: MockLocationService(permission), recorder: recorder, settingsRepository: repository
        )
    }

    func testStateForEachPermission() {
        XCTAssertEqual(makeController(permission: .notDetermined).state, .permissionRequired)
        XCTAssertEqual(makeController(permission: .denied).state, .permissionRequired)
        XCTAssertEqual(makeController(permission: .restricted).state, .unavailable(.locationRestricted))
        XCTAssertEqual(makeController(permission: .servicesDisabled).state, .unavailable(.locationServicesOff))
        XCTAssertEqual(makeController().state, .ready)
    }

    func testSettingsAffectState() {
        func state(_ settings: TrackingSettings) -> TrackingState {
            .resolve(permission: allowed, recorder: .available, settings: settings, session: .idle)
        }
        XCTAssertEqual(state(TrackingSettings(manualSessionEnabled: false)), .disabled)
        XCTAssertEqual(state(TrackingSettings(trackingPaused: true)), .paused)
    }

    func testFullSessionLifecycle() async throws {
        let id = UUID()
        let controller = makeController(recorder: MockSessionRecorder(sessionID: id))
        try await controller.startSession()
        XCTAssertEqual(controller.state, .tracking)
        XCTAssertEqual(controller.session, .active(id))
        try await controller.pauseSession()
        XCTAssertEqual(controller.state, .paused)
        try await controller.resumeSession()
        XCTAssertEqual(controller.state, .tracking)
        try await controller.endSession()
        XCTAssertEqual(controller.state, .ready)
    }

    func testInvalidTransitionsAreRejected() async {
        let controller = makeController()
        await assertThrows { try await controller.pauseSession() }
        await assertThrows { try await controller.resumeSession() }
        await assertThrows { try await controller.endSession() }
        XCTAssertEqual(controller.session, .idle)
    }

    func testRefusedSessionNeverShowsAsTracking() async {
        let controller = makeController(recorder: MockSessionRecorder(fails: true))
        await assertThrows { try await controller.startSession() }
        XCTAssertEqual(controller.state, .ready)
    }

    func testShippedRecorderCannotStartASession() async {
        let controller = makeController(recorder: UnimplementedSessionRecorder())
        XCTAssertEqual(controller.state, .unavailable(.recordingNotImplemented))
        await assertThrows { try await controller.startSession() }
        XCTAssertEqual(controller.session, .idle)
    }

    func testSettingsChangeOnlyAfterSaving() async throws {
        let repository = MockRepository()
        let controller = makeController(repository: repository)
        try await controller.updateSettings { $0.trackingPaused = true }
        let saved = await repository.settings
        XCTAssertTrue(saved.trackingPaused)

        let failing = makeController(repository: MockRepository(fails: true))
        await assertThrows { try await failing.updateSettings { $0.trackingPaused = true } }
        XCTAssertFalse(failing.settings.trackingPaused)
    }

    private func assertThrows(_ action: () async throws -> Void, line: UInt = #line) async {
        do {
            try await action()
            XCTFail("Expected an error", line: line)
        } catch {}
    }
}
