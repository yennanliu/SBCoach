import XCTest

/// Language choice, home tab, all lessons open, drill demos.
final class AppShellTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testChooseChineseInSettings() {
        let app = launch(["-resetData", "YES"])
        onboard(app)
        app.tabBars.buttons["Settings"].tap()
        app.button(containing: "Language").tap()
        app.buttons["繁體中文"].tap()

        // The UI and the lesson content switch at once, and Settings stays open.
        XCTAssertTrue(app.navigationBars["設定"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.buttons["課程"].exists)
        screenshot("settings in Chinese")
        app.tabBars.buttons["課程"].tap()
        XCTAssertTrue(app.staticTexts["找到你的站姿"].waitForExistence(timeout: 3))

        // Back to the device language (English in this test).
        app.tabBars.buttons["設定"].tap()
        app.button(containing: "語言").tap()
        app.buttons["跟隨裝置"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
    }

    func testHomeTab() {
        let app = launch(["-resetData", "YES"])
        onboard(app)
        let home = app.tabBars.buttons["Home"]
        home.tap()

        // A fresh start suggests A0 and shows no sessions this week.
        XCTAssertTrue(app.navigationBars["SBCoach"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.button(containing: "Safety & gear").exists)
        XCTAssertTrue(app.button(containing: "This week: 0 of 3 sessions").exists)
        screenshot("home")

        // Mark A0 done from Home: "Up next" moves to A1 and the last practice shows.
        app.button(containing: "Safety & gear").tap()
        let done = app.buttons["Mark as done"]
        app.scroll(to: done)
        done.tap()
        XCTAssertTrue(app.staticTexts["Done"].waitForExistence(timeout: 3))

        // One tap on Home goes back to the home page, from deep in another tab too.
        app.tabBars.buttons["Lessons"].tap()
        app.button(containing: "Find your stance").tap()
        home.tap()
        home.tap()
        XCTAssertTrue(app.navigationBars["SBCoach"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.button(containing: "Find your stance").exists)
        XCTAssertTrue(app.button(containing: "This week: 1 of 3 sessions").exists)
        XCTAssertTrue(app.button(containing: "Last: A0").exists)

        // The guides grid is below the fold on small phones, where it is not created until shown.
        let snow = app.button(containing: "What transfers to snow")
        app.scroll(to: snow)
        snow.tap()
        XCTAssertTrue(app.navigationBars.element.waitForExistence(timeout: 3))
    }

    // On the board: in a pocket the ride starts right after calibration, and the ready screen goes by.
    func testDrillDemoOnLessonAndPractice() {
        let app = launch(["-resetData", "YES", "-mount", "board"])
        onboard(app)
        let sTurn = app.button(containing: "B6")
        app.scroll(to: sTurn)
        sTurn.tap()
        XCTAssertTrue(app.text(ignoringCase: "How it looks").waitForExistence(timeout: 5))
        XCTAssertTrue(app.otherElements["drillDemo"].waitForExistence(timeout: 3))
        screenshot("demo on lesson")

        let practice = app.button(containing: "Practice")
        app.scroll(to: practice)
        practice.tap()
        // NavigationView (the iOS 15 path) pushes a moment after the tap: wait for the page.
        let calibrate = app.buttons["Start calibration"]
        XCTAssertTrue(calibrate.waitForExistence(timeout: 10))
        calibrate.tap()
        // The demo also shows on the ready screen, after calibration.
        XCTAssertTrue(app.buttons["Go"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.otherElements["drillDemo"].exists)
        screenshot("demo on practice")
    }
}
