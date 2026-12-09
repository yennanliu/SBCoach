import XCTest

/// M1: onboarding, lesson list (all open, "Next" tag), mark as done, persistence, Traditional Chinese.
final class LessonTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAllLessonsOpenAndMarkingDoneMovesNext() {
        let app = launch(["-resetData", "YES"])
        XCTAssertTrue(app.navigationBars["Welcome to SBCoach"].waitForExistence(timeout: 5))
        screenshot("onboarding")
        onboard(app)

        let a0 = app.button(containing: "Safety & gear")
        XCTAssertTrue(a0.waitForExistence(timeout: 5))
        XCTAssertTrue(a0.staticTexts["Next"].exists, "A0 is the suggested lesson")
        XCTAssertTrue(app.button(containing: "Find your stance").isEnabled, "every lesson is open from the start")
        let last = app.button(containing: "Figure 8")
        app.scroll(to: last)
        XCTAssertTrue(last.isEnabled, "even the last snowboard lesson")
        last.tap()
        XCTAssertTrue(app.navigationBars["Figure 8"].waitForExistence(timeout: 3))
        app.navigationBars.buttons.firstMatch.tap()
        for _ in 0..<8 where !a0.isHittable { app.swipeDown() }
        screenshot("lessons")

        a0.tap()
        let done = app.buttons["Mark as done"]
        app.scroll(to: done)
        done.tap()
        XCTAssertTrue(app.staticTexts["Done"].waitForExistence(timeout: 3))

        app.navigationBars.buttons.firstMatch.tap()
        let a1 = app.button(containing: "Find your stance")
        XCTAssertTrue(a1.waitForExistence(timeout: 3))
        XCTAssertTrue(a1.staticTexts["Next"].exists, "Next moves on after A0 is done")

        // Progress survives a relaunch.
        app.terminate()
        let again = launch()
        openLessons(again)
        XCTAssertTrue(again.button(containing: "Find your stance").waitForExistence(timeout: 5))
        XCTAssertTrue(again.button(containing: "Find your stance").staticTexts["Next"].exists, "progress must be saved")
    }

    func testLessonDetailInTraditionalChinese() {
        let app = launch(language: "zh-Hant", ["-resetData", "YES"])
        onboard(app, title: "歡迎使用 SBCoach", start: "開始")
        let a0 = app.button(containing: "安全與裝備")
        XCTAssertTrue(a0.waitForExistence(timeout: 5))
        a0.tap()
        XCTAssertTrue(app.staticTexts["步驟"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS %@", "YouTube")).firstMatch.exists)
        screenshot("zh-lesson")
    }

    /// S-turn plan P1: tips on the snowboard lessons and the skateboard-to-snow guide.
    func testSnowGuideAndTips() {
        let app = launch(["-resetData", "YES"])
        onboard(app)

        let guide = app.button(containing: "What transfers to snow")
        app.scroll(to: guide)
        guide.tap()
        XCTAssertTrue(app.navigationBars["From skateboard to snow"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.text(ignoringCase: "Only on snow").exists)
        screenshot("snow guide")
        app.navigationBars.buttons.firstMatch.tap()

        let sTurn = app.button(containing: "B6")  // not "S-turn": B11 is "S-turn, no foot down"
        app.scroll(to: sTurn)
        sTurn.tap()
        let mistake = app.staticTexts["Sitting back on the toe-side turn."]
        app.scroll(to: mistake)
        XCTAssertTrue(mistake.exists, "B6 lists the new common mistakes")
        let tip = app.staticTexts["Keep your feet still, as if you were strapped in."]
        app.scroll(to: tip)
        XCTAssertTrue(tip.exists, "B6 shows its tips")
    }

    /// S-turn plan step 2: the optional radius ladder sits after the S-turn and shows its goal.
    func testRadiusLadderLesson() {
        let app = launch(["-resetData", "YES", "-mount", "board"])
        onboard(app)
        let row = app.button(containing: "Radius ladder")
        app.scroll(to: row)
        XCTAssertTrue(row.isEnabled)
        row.tap()
        let goal = app.staticTexts["Link 9 turns: a third wide and slow, a third medium, a third tight and quick."]
        app.scroll(to: goal)
        XCTAssertTrue(goal.exists, "B9 shows its drill goal")
        let practice = app.button(containing: "Practice")
        app.scroll(to: practice)  // the list loads rows lazily: it may be just below the screen
        XCTAssertTrue(practice.exists)
    }

    /// S-turn plan step 3: the weekly plan counts this week's sessions and links to the lessons.
    func testWeeklyPlan() {
        let app = launch(["-resetData", "YES"])
        onboard(app)
        app.buttons["Weekly plan"].tap()
        XCTAssertTrue(app.staticTexts["This week: 0 of 3 sessions"].waitForExistence(timeout: 5))
        screenshot("weekly plan")
        let sTurns = app.button(containing: "Linked S-turns")
        app.scroll(to: sTurns)
        sTurns.tap()
        XCTAssertTrue(app.navigationBars["S-turn"].waitForExistence(timeout: 5), "a block opens its lesson")
    }

    /// S-turn plan step 4: the optional tic-tac (Part A) and figure 8 (Part B) lessons.
    func testTicTacAndFigure8Lessons() {
        let app = launch(["-resetData", "YES", "-mount", "board"])
        onboard(app)
        for (title, goal) in [("Tic-tac", "Swing the nose left and right 10 times, at an even beat."),
                              ("Figure 8", "Ride a figure 8: a full loop one way, then a full loop the other way.")] {
            let row = app.button(containing: title)
            app.scroll(to: row)
            row.tap()
            let target = app.staticTexts[goal]
            app.scroll(to: target)
            XCTAssertTrue(target.exists, "\(title) shows its drill goal")
            app.navigationBars.buttons.firstMatch.tap()
        }
    }

    /// Filming guide: how to film a run and what to look for (plan F3).
    func testFilmingGuide() {
        let app = launch(["-resetData", "YES"])
        onboard(app)
        let row = app.button(containing: "Film yourself")
        app.scroll(to: row)
        row.tap()
        XCTAssertTrue(app.navigationBars["Film yourself"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Knees"].exists || app.text(ignoringCase: "From the front").exists)
        screenshot("filming guide")
    }

    /// Weekly plan reminders: turning them on asks for notification permission and shows the time picker.
    func testPracticeReminders() {
        let app = launch(["-resetData", "YES"])
        onboard(app)
        app.buttons["Weekly plan"].tap()
        let toggle = app.switches["Remind me to practice"]
        _ = toggle.waitForExistence(timeout: 3)
        app.scroll(to: toggle)  // below the fold on small phones, where the list has not created it yet
        XCTAssertTrue(toggle.exists)
        toggle.switches.firstMatch.tap()
        // First time on this simulator: the system asks for permission.
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.buttons["Allow"]
        if allow.waitForExistence(timeout: 5) { allow.tap() }
        XCTAssertTrue(wait(for: toggle, "value == \"1\"", timeout: 5), "reminders stay on once allowed")
        XCTAssertTrue(app.datePickers.firstMatch.waitForExistence(timeout: 3), "the time picker appears")
        screenshot("reminders")
        toggle.switches.firstMatch.tap()  // leave the simulator without scheduled reminders
    }
}

/// Demos on every step, the basic-stance guide and the 4-week program.
final class DemoAndProgramTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testBasicStanceGuideAndStepDemos() {
        let app = launch(["-resetData", "YES", "-mount", "board"])
        onboard(app)
        let b1 = app.button(containing: "Basic stance")
        app.scroll(to: b1)
        b1.tap()
        XCTAssertTrue(app.otherElements["drillDemo"].waitForExistence(timeout: 5))
        // The animation's steps with a tip each, under the animation.
        XCTAssertTrue(app.staticTexts["Feet in place"].exists, "the demo lists its steps")
        let guide = app.buttons["How to stand"]
        app.scroll(to: guide)
        guide.tap()
        let warning = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH %@", "Not on the nose")).firstMatch
        XCTAssertTrue(warning.waitForExistence(timeout: 3), "the guide warns against standing on the nose")
        screenshot("how to stand")
        // Every step has its own demo.
        let step = app.descendants(matching: .any)["step-4"]
        app.scroll(to: step)
        XCTAssertTrue(step.exists)
        screenshot("step demos")
    }

    func testFourWeekProgram() {
        let app = launch(["-resetData", "YES"])
        onboard(app)
        app.buttons["Weekly plan"].tap()
        let week3 = app.buttons["programWeek-3"]
        app.scroll(to: week3)
        XCTAssertTrue(week3.exists)
        week3.tap()
        let criterion = app.staticTexts["10 linked S-turns in a row."]
        app.scroll(to: criterion)
        XCTAssertTrue(criterion.exists, "week 3 lists its success criteria")
        screenshot("program week 3")
        let lesson = app.button(containing: "B11")
        for _ in 0..<6 where !lesson.isHittable { app.swipeDown(velocity: .slow) }
        lesson.tap()
        XCTAssertTrue(app.navigationBars["S-turn, no foot down"].waitForExistence(timeout: 5), "an exercise opens its lesson")
    }
}
