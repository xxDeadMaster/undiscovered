import XCTest

/// Opens every screen in the real app and keeps a screenshot of each.
@MainActor
final class NavigationUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
    }

    func testEveryTabOpensItsScreen() {
        XCTAssertTrue(app.descendants(matching: .any)["tracking-status"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["zoom-in"].exists)
        XCTAssertTrue(app.buttons["map-style"].exists)
        app.buttons["zoom-in"].tap()
        // Satellite imagery loads over the network; allow time so the screenshot is useful.
        Thread.sleep(forTimeInterval: 6)
        screenshot("1-explore")

        open("myWorld", expecting: "The whole world is still hidden", screenshot: "2-my-world")
        open("journeys", expecting: "No journeys yet", screenshot: "3-journeys")
        open("achievements", expecting: "0 of 7 unlocked", screenshot: "4-achievements")
        open("profile", expecting: "Lifetime", screenshot: "5-profile")

        app.buttons["row-settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
        screenshot("6-settings")
        app.navigationBars.buttons.firstMatch.tap()

        XCTAssertTrue(app.buttons["row-privacy"].waitForExistence(timeout: 5))
        app.buttons["row-privacy"].tap()
        XCTAssertTrue(app.navigationBars["Privacy"].waitForExistence(timeout: 5))
        screenshot("7-privacy")
    }

    private func open(_ tab: String, expecting text: String, screenshot name: String) {
        app.buttons["tab-\(tab)"].tap()
        let match = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        XCTAssertTrue(match.waitForExistence(timeout: 10), "\(tab) did not show “\(text)”")
        Thread.sleep(forTimeInterval: 0.5)
        screenshot(name)
    }

    private func screenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
