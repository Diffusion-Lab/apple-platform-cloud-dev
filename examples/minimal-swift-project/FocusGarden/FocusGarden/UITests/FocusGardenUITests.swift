import XCTest

@MainActor
final class FocusGardenUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func makeApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        return app
    }

    private func attachScreenshot(named name: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testFocusFlowNavigationAndScreenshots() throws {
        let app = makeApp()
        app.launch()

        let startButton = app.buttons["startFocusButton"]
        XCTAssertTrue(startButton.waitForExistence(timeout: 15), "Start button should exist")
        attachScreenshot(named: "01-home-idle", app: app)

        startButton.tap()
        let bloomNotice = app.staticTexts["bloomNoticeLabel"]
        XCTAssertTrue(bloomNotice.waitForExistence(timeout: 15), "Fast test session should complete")
        attachScreenshot(named: "02-home-bloom-earned", app: app)

        let openGarden = app.descendants(matching: .any)["openGardenButton"]
        XCTAssertTrue(openGarden.waitForExistence(timeout: 5))
        openGarden.tap()

        let count = app.staticTexts["gardenCountLabel"]
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        XCTAssertEqual(count.label, "1 bloom")
        attachScreenshot(named: "03-garden-one-bloom", app: app)
    }

    func testAccessibilityAudit() throws {
        let app = makeApp()
        app.launch()

        let startButton = app.buttons["startFocusButton"]
        XCTAssertTrue(startButton.waitForExistence(timeout: 15))
        try app.performAccessibilityAudit()

        let openGarden = app.descendants(matching: .any)["openGardenButton"]
        openGarden.tap()
        XCTAssertTrue(app.staticTexts["gardenCountLabel"].waitForExistence(timeout: 5))
        try app.performAccessibilityAudit()
    }
}
