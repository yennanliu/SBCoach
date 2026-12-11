import XCTest

/// App Store screenshots, in English and Traditional Chinese: `make screenshots` (scripts/screenshots.sh).
/// Skipped in normal test runs; the script turns them on with TEST_RUNNER_SBCOACH_STORE_SCREENSHOTS=1.
/// Attachments are named `store-<language>-<n>-<screen>` and exported to build/screenshots/<language>/.
final class StoreScreenshotTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SBCOACH_STORE_SCREENSHOTS"] == "1",
                          "App Store screenshots run only from scripts/screenshots.sh")
    }

    func testStoreScreenshotsEnglish() { capture(Strings.en) }
    func testStoreScreenshotsChinese() { capture(Strings.zh) }

    /// UI labels in each language (from Localizable.xcstrings).
    private struct Strings {
        let language, welcome, start, practice, calibrate, go, stop, passed, keepPracticing, turnPath: String
        static let en = Strings(language: "en", welcome: "Welcome to SBCoach", start: "Start", practice: "Practice",
                                calibrate: "Start calibration", go: "Go", stop: "Stop", passed: "Passed",
                                keepPracticing: "Keep practicing", turnPath: "Turn path")
        static let zh = Strings(language: "zh-Hant", welcome: "歡迎使用 SBCoach", start: "開始", practice: "開始練習",
                                calibrate: "開始校正", go: "開始", stop: "停止", passed: "已通過",
                                keepPracticing: "繼續練習", turnPath: "轉彎路徑")
    }

    private func capture(_ s: Strings) {
        let app = launch(language: s.language, ["-resetData", "YES", "-mount", "board"])
        var index = 0
        func shot(_ name: String) {
            index += 1
            sleep(2)  // let animations (and the tab bar's tap highlight) settle
            screenshot("store-\(s.language)-\(index)-\(name)")
        }

        onboard(app, title: s.welcome, start: s.start)

        // 1. Lessons: the two tracks, skateboard basics then snowboard drills.
        shot("lessons")

        // 2. A snowboard drill, with its animated demo.
        let sTurn = app.button(containing: "B6")
        app.scroll(to: sTurn)
        sTurn.tap()
        XCTAssertTrue(app.otherElements["drillDemo"].waitForExistence(timeout: 5))
        shot("lesson")

        // 3–4. Calibrate and ride (the Simulator plays scripted S-turns), then the results and charts.
        let practice = app.button(containing: s.practice)
        app.scroll(to: practice)
        practice.tap()
        let calibrate = app.buttons[s.calibrate]
        XCTAssertTrue(calibrate.waitForExistence(timeout: 10))
        calibrate.tap()
        XCTAssertTrue(app.buttons[s.go].waitForExistence(timeout: 20))
        app.buttons[s.go].tap()
        XCTAssertTrue(app.buttons[s.stop].waitForExistence(timeout: 20))
        let verdict = app.staticTexts.matching(NSPredicate(format: "label IN %@", [s.passed, s.keepPracticing])).firstMatch
        XCTAssertTrue(verdict.waitForExistence(timeout: 60))
        shot("results")
        let path = app.text(ignoringCase: s.turnPath)
        app.scroll(to: path)
        shot("charts")

        // 5. Home, now with a session this week.
        app.tabBars.buttons.element(boundBy: 0).tap()
        app.tabBars.buttons.element(boundBy: 0).tap()
        shot("home")

        // 6. History.
        app.tabBars.buttons.element(boundBy: 2).tap()
        shot("history")
    }
}
