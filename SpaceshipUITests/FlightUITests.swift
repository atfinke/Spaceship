import XCTest

final class FlightUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-isolated"]
        app.launch()
        XCTAssertTrue(app.buttons["settings"].waitForExistence(timeout: 12))
    }

    private func touch(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

    private func capture(_ screen: String) {
        let image = app.frame.width > app.frame.height ? XCUIScreen.main.screenshot() : app.screenshot()
        let attachment = XCTAttachment(screenshot: image)
        attachment.name = screen
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testSettingsAndHighScoresDoNotLaunchARun() {
        capture("Title")
        app.buttons["settings"].tap()
        let sound = app.switches["sound"]
        XCTAssertTrue(sound.waitForExistence(timeout: 3))
        for control in [sound, app.switches["haptics"]] {
            XCTAssertEqual(control.value as? String, "1")
            let toggle = control.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            toggle.withOffset(CGVector(dx: -90, dy: 0)).tap()
            XCTAssertEqual(control.value as? String, "0")
            control.tap()
            XCTAssertEqual(control.value as? String, "1")
        }
        capture("Settings")
        app.buttons["done"].tap()
        app.buttons["scores"].tap()
        XCTAssertTrue(app.buttons["done"].waitForExistence(timeout: 3))
        capture("First score")
        app.buttons["done"].tap()
        XCTAssertTrue(app.buttons["settings"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["pause"].exists)
    }

    func testInterruptionPausesAndHoldingThroughLossCannotStartAnotherFlight() {
        touch(0.5, 0.9).tap()
        XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 2))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.buttons["home"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["pause"].exists)
        app.buttons["settings"].tap()
        XCTAssertTrue(app.switches["sound"].waitForExistence(timeout: 3))
        app.buttons["done"].tap()
        XCTAssertTrue(app.buttons["home"].waitForExistence(timeout: 3))
        // Resume without steering, keep the thumb down beyond the loss.
        touch(0.5, 0.91).press(forDuration: 7.2)
        XCTAssertTrue(app.buttons["scores"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["pause"].exists)
        touch(0.5, 0.91).tap()
        XCTAssertTrue(app.buttons["pause"].waitForExistence(timeout: 2))
    }

    func testEndingAFlightRequiresConfirmation() {
        let device = XCUIDevice.shared
        let isTablet = min(app.frame.width, app.frame.height) > 600
        defer { if isTablet { device.orientation = .portrait } }
        if isTablet {
            device.orientation = .landscapeLeft
            XCTAssertGreaterThan(app.frame.width, app.frame.height)
            let settings = app.buttons["settings"]
            XCTAssertTrue(settings.waitForExistence(timeout: 3))
            XCTAssertGreaterThan(settings.frame.midX, app.frame.width * 0.9)
            capture("Landscape title")
        }
        let width = min(app.frame.width, app.frame.height * 546 / 690)
        let movement = width / app.frame.width * 0.194
        touch(0.62, 0.9).press(forDuration: 0.12, thenDragTo: touch(0.62 - movement, 0.9))
        let earned = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Score 14'")).firstMatch
        XCTAssertTrue(earned.waitForExistence(timeout: 4))
        if isTablet { capture("Landscape gameplay") }
        app.buttons["pause"].tap()
        XCTAssertTrue(app.buttons["home"].waitForExistence(timeout: 3))
        if isTablet {
            device.orientation = .portrait
            XCTAssertGreaterThan(app.frame.height, app.frame.width)
            XCTAssertTrue(app.buttons["home"].waitForExistence(timeout: 3))
        }
        app.buttons["home"].tap()
        let end = app.buttons["End Flight"]
        XCTAssertTrue(end.waitForExistence(timeout: 4))
        end.tap()
        XCTAssertTrue(app.buttons["scores"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["settings"].exists)
    }

    func testSteerPauseMissAndRetry() {
        // Relative drag towards the left rock. No button or second finger is needed.
        touch(0.62, 0.9).press(forDuration: 0.12, thenDragTo: touch(0.426, 0.9))
        let pause = app.buttons["pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 3))
        let earned = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Score 14'")).firstMatch
        XCTAssertTrue(earned.waitForExistence(timeout: 4))
        capture("Intercept")
        pause.tap()
        XCTAssertTrue(app.buttons["home"].waitForExistence(timeout: 3))
        capture("Paused")
        touch(0.5, 0.92).tap()
        XCTAssertTrue(pause.waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["scores"].waitForExistence(timeout: 10))
        capture("Result")
        app.buttons["scores"].tap()
        XCTAssertTrue(app.buttons["done"].waitForExistence(timeout: 3))
        capture("High scores")
        app.buttons["done"].tap()
        touch(0.5, 0.92).tap()
        XCTAssertTrue(pause.waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["scores"].waitForExistence(timeout: 9))
        app.buttons["home"].tap()
        XCTAssertTrue(app.buttons["settings"].waitForExistence(timeout: 3))
    }
}
