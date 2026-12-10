import XCTest

/// Walks through Mimi's transitions with a pause after each, so `ios/verify/shoot.sh tour` can
/// record the simulator and cut every transition into a contact sheet of frames: stills can't
/// show motion. Each step prints "TOUR <step> <time>" to line the video up with the steps.
/// Skipped unless MIMI_TOUR is set, so the audit and flow runs don't pay for it.
final class TransitionTour: XCTestCase {
    private func mark(_ step: String) {
        print(String(format: "TOUR %@ %.3f", step, Date().timeIntervalSince1970))
    }

    private func pause(_ seconds: TimeInterval = 2.5) {
        Thread.sleep(forTimeInterval: seconds)
    }

    func testTour() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["MIMI_TOUR"] != nil, "Run with ios/verify/shoot.sh tour")
        let app = XCUIApplication()
        app.launchArguments = ["-mimiSkipOnboarding", "YES", "-mimiMute", "YES", "-mimiFresh", "YES"]
        mark("launch")
        app.launch()
        let make = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Make my list'")).firstMatch
        XCTAssertTrue(make.waitForExistence(timeout: 10), "The pick didn't open")
        pause(2)

        // The feed: the next dish rises in, then back.
        mark("feed-next")
        app.swipeUp()
        pause()
        mark("feed-back")
        app.swipeDown()
        pause()

        // The photo zooms into the dish page, and back into the photo.
        mark("dish-open")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)).tap()
        pause()
        mark("dish-back")
        app.buttons["Back"].firstMatch.tap()
        pause()

        // Make the list: it grows out of the button and counts up; a tick; Done shrinks it back.
        mark("list-make")
        make.tap()
        pause(3.5)
        mark("list-tick")
        app.buttons.matching(NSPredicate(format: "label CONTAINS '$'")).element(boundBy: 0).tap()
        pause(2)
        mark("list-close")
        app.navigationBars.buttons["Done"].tap()
        pause()
        let notNow = app.alerts.buttons["Not now"]
        if notNow.waitForExistence(timeout: 2) {
            mark("reminder-close")
            notNow.tap()
            pause(1.5)
        }

        // Browse: the craving stickers drop in, and the list bar opens the list.
        mark("tab-browse")
        app.tabBars.buttons["Browse"].tap()
        pause()
        let bar = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Your list for'")).firstMatch
        if bar.waitForExistence(timeout: 3) {
            mark("listbar-open")
            bar.tap()
            pause()
            mark("listbar-close")
            app.navigationBars.buttons["Done"].tap()
            pause()
        }

        mark("tab-list")
        app.tabBars.buttons["List"].tap()
        pause(2)
        mark("end")
    }
}
