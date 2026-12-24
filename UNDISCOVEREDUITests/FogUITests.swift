import XCTest

/// Drives the developer tools in the real app and keeps screenshots of the fog.
@MainActor
final class FogUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-map-center", "41.8826,-87.6226"]
        app.launch()
    }

    func testDiscoveringTestCellsOpensTheFog() {
        XCTAssertTrue(app.buttons["developer-tools"].waitForExistence(timeout: 30))
        wait(6)
        screenshot("20-fog-covers-chicago")
        XCTAssertFalse(app.descendants(matching: .any)["test-data-badge"].exists)

        app.buttons["developer-tools"].tap()
        XCTAssertTrue(app.buttons["dev-center"].waitForExistence(timeout: 5))
        app.buttons["dev-center"].tap()
        for frame in 1...3 { screenshot("21-reveal-frame-\(frame)") }
        wait(2)
        expect("stat-discovered", "1")
        screenshot("22-one-cell")

        app.buttons["dev-region"].tap()
        wait(2)
        expect("stat-discovered", "61")
        XCTAssertTrue(app.descendants(matching: .any)["test-data-badge"].exists)

        closeTools()
        wait(4)
        screenshot("23-region-open")

        rotate()
        screenshot("24-rotated")
        XCTAssertTrue(app.buttons["face-north"].waitForExistence(timeout: 5))
        app.buttons["face-north"].tap()
        wait(2)

        for _ in 1...3 { app.buttons["zoom-out"].tap(); wait(1) }
        wait(4)
        screenshot("25-city")
        for _ in 1...6 { app.buttons["zoom-out"].tap(); wait(1) }
        wait(4)
        screenshot("26-far-out")

        // Test data must not reach the real totals.
        app.buttons["tab-myWorld"].tap()
        XCTAssertTrue(app.staticTexts["The whole world is still hidden"].waitForExistence(timeout: 10)
            || app.descendants(matching: .any).matching(
                NSPredicate(format: "label CONTAINS 'The whole world is still hidden'")
            ).firstMatch.exists)
    }

    func testTenThousandCells() {
        XCTAssertTrue(app.buttons["developer-tools"].waitForExistence(timeout: 30))
        app.buttons["developer-tools"].tap()
        XCTAssertTrue(app.buttons["dev-close"].waitForExistence(timeout: 5))
        // Expand the sheet, which also loads its lower rows.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)))
        let fill = app.buttons["dev-10000"]
        XCTAssertTrue(fill.waitForExistence(timeout: 5))
        fill.tap()
        wait(10)
        app.buttons["dev-visited"].tap()
        wait(1)
        closeTools()
        expect("stat-discovered", "10,000")
        expect("stat-visited", "1")
        for _ in 1...3 { app.buttons["zoom-out"].tap(); wait(1) }
        for _ in 1...4 { app.swipeLeft(); app.swipeRight() }
        wait(4)
        screenshot("30-ten-thousand-cells")
    }

    private func expect(_ identifier: String, _ value: String) {
        let element = app.descendants(matching: .any)[identifier]
        XCTAssertTrue(element.waitForExistence(timeout: 5), "\(identifier) is missing")
        XCTAssertTrue(element.label.hasPrefix(value), "\(identifier) shows “\(element.label)”, not \(value)")
    }

    private func closeTools() {
        app.buttons["dev-close"].tap()
        wait(1)
    }

    private func rotate() {
        app.descendants(matching: .any)["exploration-map"].firstMatch.rotate(0.7, withVelocity: 1)
        wait(3)
    }

    private func wait(_ seconds: TimeInterval) { Thread.sleep(forTimeInterval: seconds) }

    private func screenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
