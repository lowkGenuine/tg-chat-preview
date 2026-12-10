import XCTest

final class RecordDemoTests: XCTestCase {
    func testPreviewNotificationWithoutLeavingChannel() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--record-demo"]
        app.launch()

        let channel = app.scrollViews["news-channel"]
        XCTAssertTrue(channel.waitForExistence(timeout: 10))
        let first = app.staticTexts["headline-muscles"]
        let last = app.staticTexts["headline-designers"]
        XCTAssertTrue(first.isHittable)
        sleep(2)

        let start = channel.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.79))
        let finish = channel.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.47))
        start.press(forDuration: 0.08, thenDragTo: finish, withVelocity: .slow, thenHoldForDuration: 0.42)
        sleep(1)
        start.press(forDuration: 0.08, thenDragTo: finish, withVelocity: .slow, thenHoldForDuration: 0.42)
        if !last.isHittable {
            start.press(forDuration: 0.08, thenDragTo: finish, withVelocity: .slow, thenHoldForDuration: 0.42)
        }
        XCTAssertTrue(last.isHittable)
        let position = last.frame.minY

        let banner = app.descendants(matching: .any)["new-message-notification"].firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: 10))
        sleep(2)

        banner.press(forDuration: 0.7)
        let close = app.buttons["close-preview"]
        XCTAssertTrue(close.waitForExistence(timeout: 8))
        XCTAssertTrue(app.staticTexts["have you seen MR.SEO's muscles??? they grow faster than his fanbase"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["MAX GAINS sticker"].firstMatch.exists)
        sleep(4)

        close.tap()
        let deadline = Date().addingTimeInterval(5)
        while !last.isHittable && Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        XCTAssertTrue(last.isHittable)
        XCTAssertEqual(last.frame.minY, position, accuracy: 3, "The same channel post must remain at its original position.")
        sleep(2)
    }
}
