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

    /// As a person uses it: open on a dish, make its list, close it, and the dish says it's on the
    /// list, one tap from opening it again.
    func testPickToList() {
        let app = launch(["-mimiFresh", "YES"])

        let make = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Make my list'")).firstMatch
        XCTAssertTrue(make.waitForExistence(timeout: 10), "Choice didn't open on a dish")
        make.tap()
        XCTAssertTrue(app.navigationBars["Your list"].waitForExistence(timeout: 6), "The list didn't open")
        print("FLOW list made; list open")

        // Close the list; the one-time reminder offer may follow.
        app.navigationBars.buttons["Done"].tap()
        let notNow = app.alerts.buttons["Not now"]
        if notNow.waitForExistence(timeout: 2) { notNow.tap() }

        let open = app.buttons["On your list · Open it"].firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 5), "The dish doesn't say it's on the list")
        open.tap()
        XCTAssertTrue(app.navigationBars["Your list"].waitForExistence(timeout: 5), "The list didn't reopen")
        print("FLOW back on the dish; list reopened")
    }

    /// A screen the launch args can't reach, saved next to shoot.sh's screenshots
    /// (ios/verify/shots/<name>.png) for design review. The simulator shares the Mac's disk.
    private func saveShot(_ app: XCUIApplication, _ name: String) {
        let shots = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("verify/shots")
        guard FileManager.default.fileExists(atPath: shots.path) else { return }
        try? app.screenshot().pngRepresentation.write(to: shots.appendingPathComponent("\(name).png"))
    }

    /// Browse's two empty states each show their drawing: nothing saved yet, and a search that
    /// finds nothing. Screenshots of both go to ios/verify/shots for review.
    func testBrowseEmptyStates() {
        let app = launch(["-mimiTab", "browse"])
        let saved = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Saved meals'")).firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: 10), "Browse has no Saved button")
        guard saved.label == "Saved meals, 0" else {
            print("FLOW skipped the saved empty state: something is already saved (\(saved.label))")
            return
        }
        saved.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'No saved meals yet'")).firstMatch.waitForExistence(timeout: 5),
                      "No empty saved state")
        saveShot(app, "browse-saved-empty")
        app.buttons["Back to all meals"].tap()

        let search = app.textFields["Search meals"]
        XCTAssertTrue(search.waitForExistence(timeout: 5), "No search field")
        search.tap()
        search.typeText("zzqx")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Nothing by that name'")).firstMatch.waitForExistence(timeout: 5),
                      "No empty search state")
        saveShot(app, "browse-search-empty")
        print("FLOW Browse empty states shown")
    }

    /// The price note on the pick (store total and source line) opens where the prices come from.
    func testPriceSources() {
        let app = launch([])
        let note = app.buttons.matching(NSPredicate(format: "label CONTAINS 'at the store'")).firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 10), "The pick has no tappable price note")
        note.tap()
        XCTAssertTrue(app.navigationBars["Where prices come from"].waitForExistence(timeout: 5), "The price sources sheet didn't open")
        XCTAssertTrue(app.staticTexts["These prices"].exists || app.staticTexts["THESE PRICES"].exists, "The sheet doesn't name this dish's sources")
        saveShot(app, "sources")
        app.navigationBars.buttons["Done"].tap()
        XCTAssertTrue(note.waitForExistence(timeout: 5), "Done didn't close the sheet")
        print("FLOW price note opened the sources sheet")
    }

    /// Settings opens from its launch arg, and About lists the icon licence (Phosphor, MIT), which
    /// opens its full text.
    func testSettingsCredit() {
        let app = launch(["-mimiSheet", "settings"])
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10), "-mimiSheet settings didn't open Settings")
        app.buttons["About mimi"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["About"].waitForExistence(timeout: 5), "About didn't open")

        // About is a lazy list: rows only exist once they're scrolled near.
        let feedback = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS 'Send feedback'")).firstMatch
        for _ in 0..<8 where !(feedback.exists && feedback.isHittable) { app.swipeUp() }
        XCTAssertTrue(feedback.exists && feedback.isHittable, "About has no Send feedback link")

        let credit = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH 'Phosphor Icons'")).firstMatch
        for _ in 0..<10 where !(credit.exists && credit.isHittable) { app.swipeUp() }
        XCTAssertTrue(credit.exists && credit.isHittable, "About has no visible Phosphor licence")
        print("FLOW credit element type: \(credit.elementType.rawValue)")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.lifetime = .keepAlways
        add(shot)
        print("FLOW settings opened; credit visible: \(credit.label)")
    }

    /// From Browse: the dish page has the same one button, and it makes the same list.
    func testDishToList() {
        let app = launch(["-mimiFresh", "YES", "-mimiMeal", "red-lentil-dal"])
        let make = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Make my list'")).firstMatch
        XCTAssertTrue(make.waitForExistence(timeout: 10), "The dish page has no Make my list")
        XCTAssertTrue(app.staticTexts["a serving"].exists, "The dish page doesn't show its price a serving")
        make.tap()
        XCTAssertTrue(app.navigationBars["Your list"].waitForExistence(timeout: 6), "The list didn't open")
        print("FLOW dish page made the list")
    }

    /// The list's native swipes: right checks an item off, left moves one to "At home".
    func testListSwipes() {
        let app = launch(["-mimiFresh", "YES", "-mimiSwap", "tab"])
        let status = app.progressIndicators["Items left"]
        XCTAssertTrue(status.waitForExistence(timeout: 8), "No list")
        let before = status.value as? String ?? ""
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS '$'"))

        // A short swipe shows the action; tap it.
        rows.element(boundBy: 0).swipeRight()
        let gotIt = app.buttons["Got it"]
        XCTAssertTrue(gotIt.waitForExistence(timeout: 3), "Swipe right showed no Got it")
        gotIt.tap()
        let checked = NSPredicate(format: "value != %@", before)
        expectation(for: checked, evaluatedWith: status)
        waitForExpectations(timeout: 3)
        print("FLOW swipe right: \(before) -> \(status.value ?? "")")

        // An item at home leaves the list, so the total in "N of M" drops.
        let afterCheck = status.value as? String ?? ""
        rows.element(boundBy: 1).swipeLeft()
        let atHome = app.buttons["At home"]
        XCTAssertTrue(atHome.waitForExistence(timeout: 3), "Swipe left showed no At home")
        atHome.tap()
        expectation(for: NSPredicate(format: "value != %@", afterCheck), evaluatedWith: status)
        waitForExpectations(timeout: 3)
        print("FLOW swipe left: \(afterCheck) -> \(status.value ?? "")")
    }

    /// Prints each screen's elements in the order the accessibility tree has them, close to what
    /// VoiceOver reads when swiping right, and fails on any button without a spoken name.
    func testVoiceOverReading() {
        let screens: [(String, [String])] = [
            ("choice", []),
            ("list", ["-mimiTab", "list", "-mimiSwap", "tab", "-mimiServings", "2"]),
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
