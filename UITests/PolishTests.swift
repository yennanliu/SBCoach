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
        acceptSafety(app)
        XCTAssertTrue(wait(for: start, "isEnabled == true"))
        start.tap()
        XCTAssertTrue(app.tabBars.buttons["Lessons"].waitForExistence(timeout: 5))
    }

    func testPlacementGuideAndAbout() {
        let app = launch(["-resetData", "YES"])
        onboard(app)
        app.tabBars.buttons["Settings"].tap()
        app.scroll(to: app.buttons["Phone placement guide"])
        app.buttons["Phone placement guide"].tap()
        XCTAssertTrue(app.text(ignoringCase: "Under the board (most accurate)").waitForExistence(timeout: 3))
        app.navigationBars.buttons.firstMatch.tap()
        let about = app.buttons["About & privacy"]
        app.scroll(to: about)  // below the fold on small phones
        about.tap()
        XCTAssertTrue(app.text(ignoringCase: "Privacy").waitForExistence(timeout: 3))
        screenshot("about")
    }

    func testCalibrationLinksToPlacementGuide() {
        let app = launch(["-resetData", "YES"])
        onboard(app)
        app.tabBars.buttons["Settings"].tap()
        app.scroll(to: app.buttons["Sensor check"])
        app.buttons["Sensor check"].tap()
        app.buttons["Where do I put the phone?"].tap()
        XCTAssertTrue(app.text(ignoringCase: "Under the board (most accurate)").waitForExistence(timeout: 3))
    }
}
