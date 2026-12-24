import XCTest
@testable import UNDISCOVERED

final class LocationPermissionStateTests: XCTestCase {
    private func resolve(
        _ authorization: LocationAuthorization,
        accuracy: LocationAccuracyLevel = .precise,
        servicesEnabled: Bool = true
    ) -> LocationPermissionState {
        .resolve(authorization: authorization, accuracy: accuracy, servicesEnabled: servicesEnabled)
    }

    func testEveryAuthorizationMapsToItsState() {
        XCTAssertEqual(resolve(.notDetermined), .notDetermined)
        XCTAssertEqual(resolve(.denied), .denied)
        XCTAssertEqual(resolve(.restricted), .restricted)
        XCTAssertEqual(resolve(.whenInUse), .whenInUse(.precise))
        XCTAssertEqual(resolve(.whenInUse, accuracy: .approximate), .whenInUse(.approximate))
        XCTAssertEqual(resolve(.always), .always(.precise))
    }

    func testDeviceWideSwitchOffWins() {
        XCTAssertEqual(resolve(.denied, servicesEnabled: false), .servicesDisabled)
        XCTAssertEqual(resolve(.whenInUse, servicesEnabled: false), .servicesDisabled)
    }

    func testCapabilities() {
        XCTAssertTrue(resolve(.whenInUse).allowsForegroundLocation)
        XCTAssertFalse(resolve(.whenInUse).allowsBackgroundLocation)
        XCTAssertTrue(resolve(.always).allowsBackgroundLocation)
        for state in [LocationPermissionState.notDetermined, .denied, .restricted, .servicesDisabled] {
            XCTAssertFalse(state.allowsForegroundLocation)
        }
    }
}
