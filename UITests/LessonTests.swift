import XCTest

/// M1: onboarding, lesson list, lock/unlock, mark as done, persistence, Traditional Chinese.
final class LessonTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testOnboardingThenUnlockByMarkingDone() {
        let app = launch(["-resetData", "YES"])
        XCTAssertTrue(app.navigationBars["Welcome to SBCoach"].waitForExistence(timeout: 5))
        screenshot("onboarding")
        onboard(app)

        let a0 = app.button(containing: "Safety & gear")
        XCTAssertTrue(a0.waitForExistence(timeout: 5))
        XCTAssertFalse(app.button(containing: "Find your stance").isEnabled, "A1 starts locked")
        screenshot("lessons")

        a0.tap()
        let done = app.buttons["Mark as done"]
        app.scroll(to: done)
        done.tap()
        XCTAssertTrue(app.staticTexts["Done"].waitForExistence(timeout: 3))

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.button(containing: "Find your stance").isEnabled, "A1 unlocks after A0")
        XCTAssertFalse(app.button(containing: "Standing balance").isEnabled, "A2 stays locked")

        // Progress survives a relaunch.
        app.terminate()
        let again = launch()
        XCTAssertTrue(again.button(containing: "Find your stance").waitForExistence(timeout: 5))
        XCTAssertTrue(again.button(containing: "Find your stance").isEnabled, "progress must be saved")
    }

    func testLessonDetailInTraditionalChinese() {
        let app = launch(language: "zh-Hant", ["-resetData", "YES"])
        onboardChinese(app)
        let a0 = app.button(containing: "安全與裝備")
        XCTAssertTrue(a0.waitForExistence(timeout: 5))
        a0.tap()
        XCTAssertTrue(app.staticTexts["步驟"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any).containing(NSPredicate(format: "label CONTAINS %@", "YouTube")).firstMatch.exists)
        screenshot("zh-lesson")
    }

    private func onboardChinese(_ app: XCUIApplication) {
        guard app.navigationBars["歡迎使用 SBCoach"].waitForExistence(timeout: 5) else { return }
        let safety = app.switches.firstMatch
        app.scroll(to: app.buttons["開始"])
        if safety.exists, safety.value as? String == "0" { safety.switches.firstMatch.tap() }
        app.buttons["開始"].tap()
    }
}
