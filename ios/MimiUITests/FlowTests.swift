import XCTest

/// End-to-end flows, plus a dump of what VoiceOver would read on the main screens.
/// Run with `ios/verify/shoot.sh uitest FlowTests`.
final class FlowTests: XCTestCase {
    private func launch(_ args: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-mimiSkipOnboarding", "YES", "-mimiMute", "YES"] + args
        app.launch()
        return app
    }

    /// The daily loop: swap today's pick, get the list, come back to today's dinner and tomorrow's
    /// pick, cook it, and Choice says today is done.
    func testTheDailyLoop() {
        let app = launch(["-mimiFresh", "YES"])

        let swap = app.buttons["Swap it and make my list"].firstMatch
        XCTAssertTrue(swap.waitForExistence(timeout: 10), "No swap on Choice")
        swap.tap()
        XCTAssertTrue(app.staticTexts["Estimated at the register"].waitForExistence(timeout: 6), "The list didn't open")
        print("FLOW swapped; list open")

        // Close the list sheet; the one-time reminder offer may follow.
        app.navigationBars.buttons["Done"].tap()
        let notNow = app.alerts.buttons["Not now"]
        if notNow.waitForExistence(timeout: 2) { notNow.tap() }

        XCTAssertTrue(app.staticTexts["Tomorrow"].waitForExistence(timeout: 5), "Choice didn't turn into today's dinner")
        let cook = app.buttons["Cook it"]
        XCTAssertTrue(cook.exists, "No way to cook today's dinner")
        print("FLOW today view shows tomorrow's pick")
        cook.tap()

        for _ in 0..<20 {
            if app.buttons["Done"].exists { break }
            let next = app.buttons["Next step"].exists ? app.buttons["Next step"] : app.buttons["Finish"]
            guard next.waitForExistence(timeout: 3) else { break }
            next.tap()
        }
        let done = app.buttons["Done"]
        XCTAssertTrue(done.waitForExistence(timeout: 3), "Cook mode never finished")
        let closeOutNamesTomorrow = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Tomorrow: '")).firstMatch.exists
        print("FLOW close-out names tomorrow: \(closeOutNamesTomorrow)")
        done.tap()

        XCTAssertTrue(app.staticTexts["Done for today. See you tomorrow."].waitForExistence(timeout: 4), "Choice didn't close the day")
        print("FLOW day closed")
    }

    /// The list's native swipes: right checks an item off, left moves one to "At home".
    func testListSwipes() {
        let app = launch(["-mimiFresh", "YES", "-mimiSwap", "tab"])
        let status = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'items left'")).firstMatch
        XCTAssertTrue(status.waitForExistence(timeout: 8), "No list")
        let before = status.label
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS '$'"))

        // A short swipe shows the action; tap it.
        rows.element(boundBy: 0).swipeRight()
        let gotIt = app.buttons["Got it"]
        XCTAssertTrue(gotIt.waitForExistence(timeout: 3), "Swipe right showed no Got it")
        gotIt.tap()
        let checked = NSPredicate(format: "label != %@", before)
        expectation(for: checked, evaluatedWith: status)
        waitForExpectations(timeout: 3)
        print("FLOW swipe right: \(before) -> \(status.label)")

        // An item at home leaves the list, so the total in "N of M items left" drops.
        let afterCheck = status.label
        rows.element(boundBy: 1).swipeLeft()
        let atHome = app.buttons["At home"]
        XCTAssertTrue(atHome.waitForExistence(timeout: 3), "Swipe left showed no At home")
        atHome.tap()
        expectation(for: NSPredicate(format: "label != %@", afterCheck), evaluatedWith: status)
        waitForExpectations(timeout: 3)
        print("FLOW swipe left: \(afterCheck) -> \(status.label)")
    }

    /// Prints each screen's elements in the order the accessibility tree has them, close to what
    /// VoiceOver reads when swiping right, and fails on any button without a spoken name.
    func testVoiceOverReading() {
        let screens: [(String, [String])] = [
            ("choice", []),
            ("list", ["-mimiTab", "list", "-mimiSwap", "tab", "-mimiServings", "2"]),
            ("compare", ["-mimiCompare", "miso-salmon-bowl"]),
            ("recipe", ["-mimiMeal", "black-bean-burrito-bowl"]),
            ("today", ["-mimiFresh", "YES", "-mimiSwap", "today"]),
        ]
        for (screen, args) in screens {
            let app = launch(args)
            Thread.sleep(forTimeInterval: 4)
            var namedFrames = Set<String>()
            var unnamedFrames: [String] = []
            for line in app.debugDescription.split(separator: "\n") {
                let text = line.trimmingCharacters(in: .whitespaces)
                let kinds = ["Button", "StaticText", "Image", "Cell", "Switch", "Slider", "TextField", "SearchField", "Link"]
                guard let kind = kinds.first(where: { text.hasPrefix($0 + ",") }) else { continue }
                let label = text.range(of: "label: '").map { String(text[$0.upperBound...].prefix { $0 != "'" }) } ?? ""
                // "{{338.0, 66.0}, {44.0, 44.0}}": the element's frame.
                let rect: String = {
                    guard let start = text.range(of: "{{") else { return "" }
                    let rest = text[start.lowerBound...]
                    return rest.range(of: "}}").map { String(rest[..<$0.upperBound]) } ?? String(rest)
                }()
                if kind == "Button" {
                    if label.isEmpty { unnamedFrames.append(rect) } else { namedFrames.insert(rect) }
                }
                if !label.isEmpty || kind == "Button" {
                    print("VO \(screen) | \(kind) | \(label.isEmpty ? "<no label>" : label)")
                }
            }
            // SwiftUI hosts a Menu in a UIKit button with the same frame as the named one; that's
            // one control, not a second stop. Anything else without a name fails.
            let unnamed = unnamedFrames.filter { !namedFrames.contains($0) }
            unnamed.forEach { print("VO \(screen) | unnamed | \($0)") }
            XCTAssertEqual(unnamed.count, 0, "\(screen): \(unnamed.count) buttons VoiceOver can't name")
            app.terminate()
        }
    }
}
