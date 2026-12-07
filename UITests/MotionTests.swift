import XCTest

/// M2: voice-guided calibration and the live sensor check, using the Simulator's scripted motion.
final class MotionTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testCalibrateThenRecordCSV() {
        let app = launch(["-resetData", "YES"])
        onboard(app)
        app.tabBars.buttons["Settings"].tap()
        app.scroll(to: app.buttons["Sensor check"])
        app.buttons["Sensor check"].tap()

        let start = app.buttons["Start calibration"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(app.staticTexts["Stand still"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["Edge angle"].waitForExistence(timeout: 15), "calibration should succeed")

        // The scripted ride rocks heel ↔ toe: both edges should show up on the gauge.
        XCTAssertTrue(app.staticTexts["Toe edge"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["Heel edge"].waitForExistence(timeout: 6))
        screenshot("live gauge")

        app.buttons["Record"].tap()
        sleep(3)
        app.buttons["Stop and save CSV"].tap()
        let csv = app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS %@", "sensor-check.csv")).firstMatch
        XCTAssertTrue(csv.waitForExistence(timeout: 3), "the saved CSV should be offered for sharing")
    }
}
