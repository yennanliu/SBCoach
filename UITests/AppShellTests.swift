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
}
