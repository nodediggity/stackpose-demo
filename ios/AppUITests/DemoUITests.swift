import XCTest

/// Against the deployed demo at demo.stackpose.dev, signed out. Each test sends one request, well under the demo's
/// rate limit.
@MainActor
final class DemoUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    func test_oneCallThreeUpstreams_showsTheShapedAnswerAndEachStepsTime() {
        let app = launch()
        open("One call, three upstreams", in: app)

        app.buttons["send"].tap()

        XCTAssertTrue(element("name", in: app).waitForExistence(timeout: 15))
        XCTAssertTrue(element("name", in: app).label.contains("Ada Lovelace"))
        XCTAssertTrue(scroll(to: "timing-recommendations", in: app).exists)
    }

    func test_whenInventoryFails_theAnswerIsPartialAndSaysSo() {
        let app = launch()
        open("When upstreams fail", in: app)
        choose("fail", in: "inventoryMode", app: app)

        app.buttons["send"].tap()

        XCTAssertTrue(app.staticTexts["In the app"].waitForExistence(timeout: 15))
        XCTAssertTrue(scroll(to: "inStock", in: app).label.contains("Unknown: the answer is partial"))
        XCTAssertTrue(scroll(to: "header-x-stackpose-partial", in: app).exists)
    }

    func test_signedOut_aRouteThatNeedsATokenIsRefused() {
        let app = launch()
        open("Your token's claims", in: app)

        app.buttons["send"].tap()

        XCTAssertTrue(element("errorCode", in: app).waitForExistence(timeout: 15))
        XCTAssertEqual(element("errorCode", in: app).label, "invalid_token")
        XCTAssertTrue(scroll(to: "header-www-authenticate", in: app).exists)
    }

    func test_appVersion1_getsTheAnswerWithoutPronouns() {
        let app = launch()
        open("App versions", in: app)
        choose("1.4.0", in: "appVersion", app: app)

        app.buttons["send"].tap()

        XCTAssertTrue(element("pronouns", in: app).waitForExistence(timeout: 15))
        XCTAssertTrue(element("pronouns", in: app).label.contains("Not in this version's answer"))
    }

    func test_featureIcons_areHiddenFromVoiceOver() {
        let app = launch()
        let row = app.buttons["When upstreams fail"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        // VoiceOver reads the row as one element, by its label: the icon's name mustn't be in it.
        XCTAssertEqual(row.label, "When upstreams fail, A product page that survives a broken API")

        open("When upstreams fail", in: app)

        let summary = element("summary", in: app)
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        XCTAssertTrue(summary.label.hasPrefix("Each part of this product comes from its own upstream call"), summary.label)
    }

    // MARK: - Helpers

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-signedOut"]
        app.launch()
        return app
    }

    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func open(_ demo: String, in app: XCUIApplication) {
        let link = app.buttons[demo]
        if !link.waitForExistence(timeout: 5) { app.swipeUp() }
        link.tap()
    }

    private func choose(_ option: String, in picker: String, app: XCUIApplication) {
        element(picker, in: app).tap()
        let item = app.buttons[option].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        item.tap()
    }

    /// The list is lazy: rows below the screen don't exist until scrolled to.
    private func scroll(to identifier: String, in app: XCUIApplication) -> XCUIElement {
        let target = element(identifier, in: app)
        for _ in 0..<6 where !target.exists {
            app.swipeUp()
        }
        return target
    }
}
