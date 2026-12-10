import XCTest

extension XCTestCase {
    /// Launches the app in a given language, with extra launch arguments (e.g. `-mount board`).
    @discardableResult
    func launch(language: String = "en", _ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(language))",
                               "-AppleLocale", language == "en" ? "en_US" : "zh_TW"] + arguments
        // TEST_RUNNER_SBCOACH_LEGACY_NAV=1 xcodebuild test …: run the app with the iOS 15 navigation.
        if ProcessInfo.processInfo.environment["SBCOACH_LEGACY_NAV"] == "1" {
            app.launchArguments += ["-legacyNavigation", "YES"]
            print("SBCoach UI test: launching with the iOS 15 navigation (-legacyNavigation YES)")
        }
        app.launch()
        return app
    }

    /// Attaches a screenshot to the test result (kept even when the test passes).
    func screenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Completes onboarding if it is showing (accepting the safety notice when there is one),
    /// then opens the Lessons tab (the app opens on Home).
    func onboard(_ app: XCUIApplication, title: String = "Welcome to SBCoach", start: String = "Start") {
        if app.navigationBars[title].waitForExistence(timeout: 5) {
            let startButton = app.buttons[start]
            app.scroll(to: startButton)
            // Rarely, Start stays disabled after the switch turned on (seen on simulators): accept again.
            var enabled = false
            for _ in 0..<3 where !enabled {
                acceptSafety(app)
                enabled = wait(for: startButton, "isEnabled == true", timeout: 3)
            }
            XCTAssertTrue(enabled, "Start stays disabled: the safety switch did not turn on")
            startButton.tap()
        }
        openLessons(app)
    }

    /// Taps the second tab, Lessons, whatever the language.
    func openLessons(_ app: XCUIApplication) {
        let lessons = app.tabBars.buttons.element(boundBy: 1)
        XCTAssertTrue(lessons.waitForExistence(timeout: 5))
        lessons.tap()
    }

    /// Turns the safety switch on. On a slow CI simulator a single tap is sometimes dropped,
    /// so tap the inner switch, check that its value really changed, and retry.
    func acceptSafety(_ app: XCUIApplication) {
        let row = app.switches.firstMatch
        guard row.exists else { return }
        for _ in 0..<3 where row.value as? String == "0" {
            row.switches.firstMatch.tap()
            _ = wait(for: row, "value == \"1\"", timeout: 2)
        }
    }

    /// Waits until `element` matches `predicate`; returns whether it did.
    func wait(for element: XCUIElement, _ predicate: String, timeout: TimeInterval = 5) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: predicate), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}

extension XCUIApplication {
    /// First button whose label contains `text`.
    func button(containing text: String) -> XCUIElement {
        buttons.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// Scrolls until `element` sits between the navigation bar and the tab bar (at most 20 moves).
    /// Slow swipes: a fast one can fling a row that was just below the screen past the top on small phones.
    /// `isHittable` alone is not enough: a row left just under the navigation bar counts as hittable, but a
    /// tap on its centre lands on the bar and does nothing (seen on the iPhone SE in CI). Such a row is
    /// dragged a little way down instead.
    func scroll(to element: XCUIElement) {
        for _ in 0..<20 {
            switch position(of: element) {
            case .visible: return
            case .underTopBar: nudgeDown()
            case .belowOrHidden: swipeUp(velocity: .slow)
            }
        }
    }

    private enum Position { case visible, underTopBar, belowOrHidden }

    private func position(of element: XCUIElement) -> Position {
        guard element.exists, element.isHittable else { return .belowOrHidden }
        let navigationBar = navigationBars.firstMatch
        let tabBar = tabBars.firstMatch
        let top = navigationBar.exists ? navigationBar.frame.maxY : 0
        let bottom = tabBar.exists ? tabBar.frame.minY : windows.firstMatch.frame.maxY
        let mid = element.frame.midY
        if mid < top + 8 { return .underTopBar }
        if mid > bottom - 8 { return .belowOrHidden }
        return .visible
    }

    /// Drags the content down by about a fifth of the screen: no fling, so the row stays in view.
    private func nudgeDown() {
        let from = coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
        from.press(forDuration: 0.1, thenDragTo: coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)))
    }
}

extension XCUIApplication {
    /// Static text matched ignoring case: list section headers are capitalized on iOS 18 but not on iOS 26+.
    func text(ignoringCase label: String) -> XCUIElement {
        staticTexts.matching(NSPredicate(format: "label ==[c] %@", label)).firstMatch
    }
}
