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

        let calibrate = app.buttons["Start calibration"]
        XCTAssertTrue(calibrate.waitForExistence(timeout: 10), "the practice page should open")
        calibrate.tap()
        XCTAssertTrue(app.buttons["Go"].waitForExistence(timeout: 20), "calibration should finish")
        app.buttons["Go"].tap()
        // Go → 4 s spoken countdown → ride. Slow CI runners have taken more than 8 s.
        XCTAssertTrue(app.buttons["Stop"].waitForExistence(timeout: 20), "the ride should start")
        // Wait for the verdict, not a section header (iOS 18 shows headers in capitals).
        let verdict = app.staticTexts.matching(NSPredicate(format: "label IN %@", ["Passed", "Keep practicing"])).firstMatch
        XCTAssertTrue(verdict.waitForExistence(timeout: timeout), "results should appear")
    }

    /// S-turn plan step 5: the graduation drill counts pushes. The simulated ride never pushes, so it passes
    /// and the phone answers the "no foot down" self-check item.
    func testNoFootDownGraduation() {
        let app = launch(["-resetData", "YES", "-mount", "board"])
        onboard(app)
        practice(app, lesson: "B11", timeout: 80)
        XCTAssertTrue(app.staticTexts["Passed"].exists, "10 linked turns without pushing should pass B11")
        // The last of the details. Not `scroll(to:)`: it swipes until hittable and can push the row off screen.
        let pushes = app.staticTexts["Pushes / foot down, 0×"]
        for _ in 0..<4 where !pushes.exists { app.swipeUp() }
        XCTAssertTrue(pushes.exists, "B11 shows the pushes it counted")
        let item = app.switches["I didn't put a foot down to keep my balance."]
        app.scroll(to: item)
        XCTAssertTrue(item.exists)
        screenshot("no foot down results")
    }

    func testSTurnsPassEarlyAndShowInHistory() {
        let app = launch(["-resetData", "YES", "-mount", "board"])
        onboard(app)
        practice(app, lesson: "B6", timeout: 60)  // not "S-turn": B11 is "S-turn, no foot down"
        XCTAssertTrue(app.staticTexts["Passed"].exists, "scripted S-turns should pass B6")
        XCTAssertTrue(app.staticTexts["Linked turns"].exists)
        screenshot("S-turn results")
        let path = app.text(ignoringCase: "Turn path")
        app.scroll(to: path)
        screenshot("S-turn charts")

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

    /// Phone in a pocket: one tap on Start, then calibration, countdown and ride run hands-free (taking the
    /// phone out to tap Go would move it and spoil the calibration). The ride needs a press and hold to stop.
    func testPocketRideStartsByItself() {
        let app = launch(["-resetData", "YES", "-mount", "pocket"])
        onboard(app)
        app.tabBars.buttons["Lessons"].tap()
        let row = app.button(containing: "B6")
        app.scroll(to: row)
        row.tap()
        let practice = app.button(containing: "Practice")
        app.scroll(to: practice)
        practice.tap()

        let calibrate = app.buttons["Start calibration"]
        XCTAssertTrue(calibrate.waitForExistence(timeout: 10), "the practice page should open")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "leave the phone in your pocket")).firstMatch.exists, "the page says the ride starts by itself")
        calibrate.tap()
        // 8 s to pocket the phone, 6.5 s of calibration, 4 s countdown: no tap on Go.
        let stop = app.buttons["Stop"]
        XCTAssertTrue(stop.waitForExistence(timeout: 40), "the ride should start without a tap")
        XCTAssertEqual(app.navigationBars.firstMatch.buttons.count, 0, "no Back button while riding")
        stop.tap()
        XCTAssertTrue(app.staticTexts["Press and hold to stop."].waitForExistence(timeout: 3), "a tap alone doesn't stop")
        stop.press(forDuration: 1.2)
        // A few seconds of riding can't pass B6 and the ride has 45 s left: only Stop ends it this soon.
        XCTAssertTrue(app.staticTexts["Keep practicing"].waitForExistence(timeout: 10), "holding Stop should end the ride")
        screenshot("pocket results")
    }

    func testBalanceDrillFailsWithATip() {
        let app = launch(["-resetData", "YES", "-mount", "board"])
        onboard(app)
        practice(app, lesson: "Standing balance", timeout: 70)
        XCTAssertTrue(app.staticTexts["Keep practicing"].exists, "S-turns are not standing still")
        XCTAssertTrue(app.staticTexts["Bend your knees a little and keep your weight centered over the board."].exists)
        screenshot("balance results")
    }

    /// Basic stance (B1): the phone checks the board stays level and steady. Simulated S-turns are neither.
    func testBasicStanceDrill() {
        let app = launch(["-resetData", "YES", "-mount", "board"])
        onboard(app)
        practice(app, lesson: "Basic stance", timeout: 40)
        XCTAssertTrue(app.staticTexts["Keep practicing"].exists, "S-turns are not a still, level stance")
        let balance = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Off centre, heel")).firstMatch
        for _ in 0..<4 where !balance.exists { app.swipeUp() }
        XCTAssertTrue(balance.exists, "B1 shows how far off centre the weight was")
        screenshot("stance results")
    }
}
