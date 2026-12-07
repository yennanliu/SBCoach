import XCTest

extension XCTestCase {
    /// Launches the app in a given language, with extra launch arguments (e.g. `-unlockAll YES`).
    @discardableResult
    func launch(language: String = "en", _ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(language))",
                               "-AppleLocale", language == "en" ? "en_US" : "zh_TW"] + arguments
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

    /// Completes onboarding if it is showing (accepting the safety notice when there is one).
    func onboard(_ app: XCUIApplication) {
        guard app.navigationBars["Welcome to SBCoach"].waitForExistence(timeout: 5) else { return }
        let safety = app.switches.firstMatch
        app.scroll(to: app.buttons["Start"])
        if safety.exists, safety.value as? String == "0" { safety.switches.firstMatch.tap() }
        app.buttons["Start"].tap()
    }
}

extension XCUIApplication {
    /// First button whose label contains `text`.
    func button(containing text: String) -> XCUIElement {
        buttons.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// Swipes up until `element` is hittable (at most 8 swipes).
    func scroll(to element: XCUIElement) {
        var swipes = 0
        while !element.isHittable && swipes < 8 {
            swipeUp()
            swipes += 1
        }
    }
}

extension XCUIApplication {
    /// Static text matched ignoring case: list section headers are capitalized on iOS 18 but not on iOS 26+.
    func text(ignoringCase label: String) -> XCUIElement {
        staticTexts.matching(NSPredicate(format: "label ==[c] %@", label)).firstMatch
    }
}
