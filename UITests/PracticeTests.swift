import XCTest

/// M4: the practice loop (calibrate → ride → results) and history, with the Simulator's scripted S-turns.
final class PracticeTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// Opens a lesson, calibrates, rides, and waits for the results screen.
    /// `timeout` must exceed the drill's recording limit (45 s at most): slow CI runners may not pass early.
    private func practice(_ app: XCUIApplication, lesson: String, timeout: TimeInterval) {
        app.tabBars.buttons["Lessons"].tap()
        let row = app.button(containing: lesson)
        app.scroll(to: row)
        row.tap()
        let practice = app.button(containing: "Practice")
        app.scroll(to: practice)
        practice.tap()

        app.buttons["Start calibration"].tap()
        XCTAssertTrue(app.buttons["Go"].waitForExistence(timeout: 20), "calibration should finish")
        app.buttons["Go"].tap()
        XCTAssertTrue(app.buttons["Stop"].waitForExistence(timeout: 8), "the ride should start")
        // Wait for the verdict, not a section header (iOS 18 shows headers in capitals).
        let verdict = app.staticTexts.matching(NSPredicate(format: "label IN %@", ["Passed", "Keep practicing"])).firstMatch
        XCTAssertTrue(verdict.waitForExistence(timeout: timeout), "results should appear")
    }

    func testSTurnsPassEarlyAndShowInHistory() {
        let app = launch(["-resetData", "YES", "-unlockAll", "YES", "-mount", "board"])
        onboard(app)
        practice(app, lesson: "S-turn", timeout: 60)
        XCTAssertTrue(app.staticTexts["Passed"].exists, "scripted S-turns should pass B6")
        XCTAssertTrue(app.staticTexts["Linked turns"].exists)
        screenshot("S-turn results")

        // Self-check: the phone agrees the arcs were even; the rider adds one answer of their own.
        let knees = app.switches["My knees stayed bent and soft."]
        app.scroll(to: knees)
        knees.switches.firstMatch.tap()
        XCTAssertTrue(wait(for: knees, "value == \"1\""), "the self-check answer should stick")
        let phone = app.staticTexts["Phone: yes"]
        app.scroll(to: phone)
        XCTAssertTrue(phone.exists, "the phone judges even arcs on S-turns")
        screenshot("self-check")

        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.text(ignoringCase: "Best 100").waitForExistence(timeout: 5), "the run should be in History")
        XCTAssertTrue(app.staticTexts["Self-check 1 of 8"].exists, "the self-check is saved with the run")
    }

    func testBalanceDrillFailsWithATip() {
        let app = launch(["-resetData", "YES", "-unlockAll", "YES", "-mount", "board"])
        onboard(app)
        practice(app, lesson: "Standing balance", timeout: 70)
        XCTAssertTrue(app.staticTexts["Keep practicing"].exists, "S-turns are not standing still")
        XCTAssertTrue(app.staticTexts["Bend your knees a little and keep your weight centered over the board."].exists)
        screenshot("balance results")
    }
}
