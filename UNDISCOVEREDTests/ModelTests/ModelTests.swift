import XCTest
@testable import UNDISCOVERED

final class ModelTests: XCTestCase {
    func testNewJourneyStartsEmptyAndRecording() {
        let journey = Journey(startDate: Fixture.date)
        XCTAssertEqual(journey.status, .recording)
        XCTAssertEqual(journey.distanceMeters, 0)
        XCTAssertNil(journey.endDate)
    }

    func testProfileNameIsTrimmedLimitedAndNeverBlank() {
        XCTAssertEqual(ExplorerProfile.sanitizedName("  Nova \n"), "Nova")
        XCTAssertNil(ExplorerProfile.sanitizedName("   "))
        XCTAssertEqual(ExplorerProfile.sanitizedName(String(repeating: "a", count: 99))?.count, 30)
    }

    func testProfileInitials() {
        XCTAssertEqual(ExplorerProfile(name: "ada lovelace king", createdAt: Fixture.date).initials, "AL")
        XCTAssertEqual(ExplorerProfile(name: "Explorer", createdAt: Fixture.date).initials, "E")
    }

    func testJourneyRouteDescription() {
        var journey = Journey(startDate: Fixture.date)
        XCTAssertNil(journey.routeDescription)
        journey.endPlaceName = "Pilsen"
        XCTAssertEqual(journey.routeDescription, "Pilsen")
        journey.startPlaceName = "The Loop"
        XCTAssertEqual(journey.routeDescription, "The Loop to Pilsen")
        journey.endPlaceName = "The Loop"
        XCTAssertEqual(journey.routeDescription, "The Loop")
    }

    func testDefaultTrackingSettingsNeverTrackAutomatically() {
        XCTAssertFalse(TrackingSettings.default.automaticTrackingEnabled)
        XCTAssertTrue(TrackingSettings.default.manualSessionEnabled)
        XCTAssertFalse(TrackingSettings.default.trackingPaused)
    }
}
