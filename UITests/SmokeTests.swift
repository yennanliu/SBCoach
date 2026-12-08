import XCTest

/// The app launches and shows its main tabs.
final class SmokeTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testLaunchShowsTabs() {
        let app = launch()
        onboard(app)
        XCTAssertTrue(app.tabBars.buttons["Lessons"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.tabBars.buttons["History"].exists)
        XCTAssertTrue(app.tabBars.buttons["Home"].exists)
        screenshot("launch")
    }
}
