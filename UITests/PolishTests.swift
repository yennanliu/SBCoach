import XCTest

/// M5: safety acknowledgement, placement guide, About & privacy.
final class PolishTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testStartRequiresSafetyAcknowledgement() {
        let app = launch(["-resetData", "YES"])
        XCTAssertTrue(app.navigationBars["Welcome to SBCoach"].waitForExistence(timeout: 5))
        let start = app.buttons["Start"]
        app.scroll(to: start)
        XCTAssertFalse(start.isEnabled, "Start must wait for the safety notice")
        app.switches["I understand and will ride safely"].switches.firstMatch.tap()
        XCTAssertTrue(start.isEnabled)
        start.tap()
        XCTAssertTrue(app.tabBars.buttons["Lessons"].waitForExistence(timeout: 5))
    }

    func testPlacementGuideAndAbout() {
        let app = launch(["-resetData", "YES"])
        onboard(app)
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Phone placement guide"].tap()
        XCTAssertTrue(app.header("Under the board (most accurate)").waitForExistence(timeout: 3))
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["About & privacy"].tap()
        XCTAssertTrue(app.header("Privacy").waitForExistence(timeout: 3))
        screenshot("about")
    }

    func testCalibrationLinksToPlacementGuide() {
        let app = launch(["-resetData", "YES"])
        onboard(app)
        app.tabBars.buttons["Settings"].tap()
        app.buttons["Sensor check"].tap()
        app.buttons["Where do I put the phone?"].tap()
        XCTAssertTrue(app.header("Under the board (most accurate)").waitForExistence(timeout: 3))
    }
}

private extension XCUIApplication {
    /// A list section header. iOS 18 shows headers in capitals, iOS 26+ does not: match ignoring case.
    func header(_ text: String) -> XCUIElement {
        staticTexts.matching(NSPredicate(format: "label ==[c] %@", text)).firstMatch
    }
}
