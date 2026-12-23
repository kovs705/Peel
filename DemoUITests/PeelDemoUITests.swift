import XCTest

@MainActor
final class PeelDemoUITests: XCTestCase {
    func testButtonAndFilm() {
        let app = XCUIApplication()
        app.launch()
        let save = app.buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        app.buttons["Color"].tap()
        XCTAssertTrue(app.textFields["Hex color"].waitForExistence(timeout: 1))
        app.buttons["Blur"].tap()
        save.tap()
        XCTAssertTrue(app.buttons["Saved"].waitForExistence(timeout: 1))
        XCTAssertTrue(save.waitForExistence(timeout: 3))

        let center = save.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let tab = center.withOffset(CGVector(dx: 121, dy: 0))
        let partial = center.withOffset(CGVector(dx: 72, dy: 80))
        tab.press(forDuration: 0.1, thenDragTo: partial, withVelocity: .slow, thenHoldForDuration: 0.35)
        XCTAssertTrue(app.staticTexts["Pull the loose film down to peel it off."].waitForExistence(timeout: 2))
        XCTAssertTrue(save.exists)
        app.buttons["Start again"].tap()
        XCTAssertTrue(app.staticTexts["Drag the tab down or tap the button."].waitForExistence(timeout: 2))

        app.buttons["Clear"].tap()
        app.buttons["Left"].tap()
        app.buttons["Plain"].tap()
        let left = center.withOffset(CGVector(dx: -121, dy: 0))
        let end = center.withOffset(CGVector(dx: -100, dy: 285))
        left.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.5)
        XCTAssertTrue(app.staticTexts["Tap ↺ to replace the film."].waitForExistence(timeout: 2))
        save.tap()
        XCTAssertTrue(app.buttons["Saved"].waitForExistence(timeout: 1))
        app.buttons["Start again"].tap()
        XCTAssertTrue(app.staticTexts["Drag the tab down or tap the button."].waitForExistence(timeout: 2))
    }
}
