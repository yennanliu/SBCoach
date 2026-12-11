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
        // "Stand still" shows for only 3.5 s, 8 s after the tap (5 s with the phone on the board): a slow CI runner can poll right past it.
        // Accept either calibration step, then wait for the result.
        let step = app.staticTexts.matching(NSPredicate(format: "label IN %@", ["Stand still", "Lean onto your toes and hold"])).firstMatch
        XCTAssertTrue(step.waitForExistence(timeout: 16), "calibration should start")
        XCTAssertTrue(app.staticTexts["Edge angle"].waitForExistence(timeout: 20), "calibration should succeed")

        // The scripted ride rocks heel ↔ toe: both edges should show up on the gauge.
        XCTAssertTrue(app.staticTexts["Toe edge"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["Heel edge"].waitForExistence(timeout: 6))
        screenshot("live gauge")

        app.buttons["Record"].tap()
        sleep(3)
        app.buttons["Stop and save CSV"].tap()
        let csv = app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS %@", "sensor-check.csv")).firstMatch
        XCTAssertTrue(csv.waitForExistence(timeout: 3), "the saved CSV should be offered for sharing")

        // A labelled run for the push-detection check: the label ends the file name.
        let option = app.buttons["With pushes"]
        XCTAssertTrue(option.waitForExistence(timeout: 3))
        option.tap()
        let picked = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: option)
        XCTAssertEqual(XCTWaiter.wait(for: [picked], timeout: 3), .completed, "the label should be picked")
        app.buttons["Record"].tap()
        let stop = app.buttons["Stop and save CSV"]
        XCTAssertTrue(stop.waitForExistence(timeout: 3), "recording should start")
        sleep(2)
        stop.tap()
        let labelled = app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS %@", "_pushes.csv")).firstMatch
        XCTAssertTrue(labelled.waitForExistence(timeout: 3), "the labelled CSV should be offered for sharing")
    }
}
