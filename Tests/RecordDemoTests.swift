import XCTest

final class RecordDemoTests: XCTestCase {
    func testReplyFromNotificationWithoutLeavingChannel() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--record-demo"]
        app.launch()

        let channel = app.scrollViews["news-channel"]
        XCTAssertTrue(channel.waitForExistence(timeout: 10))
        let banner = app.descendants(matching: .any)["new-message-notification"].firstMatch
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
        XCTAssertTrue(banner.waitForExistence(timeout: 10))
        sleep(2)

        banner.press(forDuration: 0.7)
        let close = app.buttons["close-preview"]
        XCTAssertTrue(close.waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["attach-media"].isHittable)
        XCTAssertTrue(app.buttons["send-options"].isHittable)
        XCTAssertTrue(app.staticTexts["have you seen MR.SEO's muscles??? they grow faster than his fanbase"].exists)
        sleep(2)

        let reply = app.descendants(matching: .any)["reply-field"].firstMatch
        XCTAssertTrue(reply.isHittable)
        reply.tap()
        let response = "YEAHH dude his physique is insane.."
        for chunk in ["YEAHH", " dude", " his", " physique", " is", " insane.."] {
            app.typeText(chunk)
            usleep(250_000)
        }
        sleep(1)
        app.buttons["send-options"].tap()
        let send = app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@", "Send message", "send-message")).firstMatch
        XCTAssertTrue(send.waitForExistence(timeout: 5))
        sleep(1)
        send.tap()
        XCTAssertTrue(app.staticTexts[response].waitForExistence(timeout: 5))
        sleep(2)

        close.tap()
        XCTAssertTrue(channel.waitForExistence(timeout: 5))
        XCTAssertTrue(last.isHittable, "The same channel post must remain on screen after closing the preview.")
        sleep(2)
    }
}
