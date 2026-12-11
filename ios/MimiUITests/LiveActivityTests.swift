import XCTest

/// The shop on the Lock Screen: ticking off the first item starts it, and Got it there ticks off the
/// next item in the app's list. Read from Notification Center, which shows the same Live Activity.
/// Run with `ios/verify/shoot.sh uitest LiveActivityTests`.
final class LiveActivityTests: XCTestCase {
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    func testShopOnLockScreen() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-mimiSkipOnboarding", "YES", "-mimiMute", "YES", "-mimiFresh", "YES", "-mimiSwap", "tab"]
        app.launch()

        let status = app.progressIndicators["Items left"]
        XCTAssertTrue(status.waitForExistence(timeout: 8), "No list")
        let fresh = status.value as? String ?? ""
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS '$'"))
        rows.element(boundBy: 0).tap()
        expectation(for: NSPredicate(format: "value != %@", fresh), evaluatedWith: status)
        waitForExpectations(timeout: 3)
        let afterTick = status.value as? String ?? ""
        print("FLOW ticked one in the app: \(afterTick)")

        // Leave the app and pull down Notification Center, where the activity shows.
        XCUIDevice.shared.press(.home)
        let top = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.005))
        top.press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.7)))

        let gotIt = springboard.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Got it'")).firstMatch
        XCTAssertTrue(gotIt.waitForExistence(timeout: 8), "No shop on the Lock Screen")
        // A fresh install asks once whether Mimi may show Live Activities.
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 2) { allow.tap() }
        let count = springboard.staticTexts.matching(NSPredicate(format: "label ENDSWITH ' left'")).firstMatch
        let before = count.exists ? count.label : ""
        print("FLOW on the Lock Screen: \(before) · \(gotIt.label)")
        saveShot("live-activity-lockscreen")

        gotIt.tap()
        if !before.isEmpty {
            expectation(for: NSPredicate(format: "label != %@", before), evaluatedWith: count)
            waitForExpectations(timeout: 8)
            print("FLOW Got it on the Lock Screen: \(before) -> \(count.label)")
        }
        saveShot("live-activity-lockscreen-after")

        // Back in Mimi, the list counts the item ticked off on the Lock Screen.
        springboard.swipeUp()
        app.activate()
        XCTAssertTrue(status.waitForExistence(timeout: 5))
        expectation(for: NSPredicate(format: "value != %@", afterTick), evaluatedWith: status)
        waitForExpectations(timeout: 5)
        print("FLOW back in the app: \(afterTick) -> \(status.value ?? "")")
    }

    /// Saved next to shoot.sh's screenshots (ios/verify/shots/<name>.png) for design review.
    private func saveShot(_ name: String) {
        let shots = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("verify/shots")
        guard FileManager.default.fileExists(atPath: shots.path) else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: shots.appendingPathComponent("\(name).png"))
    }
}
