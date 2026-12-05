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

    /// Adding a leftover dinner from today's list puts it on this week's list with today's dinner.
    func testLeftoverDinnerJoinsTheWeek() {
        let app = launch(["-mimiTab", "list", "-mimiSwap", "tab", "-mimiServings", "2", "-mimiWeek", "clear", "-mimiScroll", "leftovers"])

        let add = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Add ' AND label ENDSWITH ' to this week'")).firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 10), "No leftover dinner to add")
        let name = add.label.replacingOccurrences(of: "Add ", with: "").replacingOccurrences(of: " to this week", with: "")
        print("FLOW adding \(name)")
        add.tap()

        XCTAssertTrue(app.buttons["\(name) is in this week"].waitForExistence(timeout: 3), "The add button didn't turn into 'in this week'")
        let see = app.buttons["See this week’s list"]
        XCTAssertTrue(see.waitForExistence(timeout: 3), "No way to the week list")
        see.tap()

        XCTAssertTrue(app.staticTexts["Week total"].waitForExistence(timeout: 3), "The week list didn't open")
        XCTAssertTrue(app.staticTexts[name].exists, "\(name) isn't on the week")
        let register = app.staticTexts["At the register, about"].exists
        print("FLOW week opened with \(name); register line shown: \(register)")
    }

    /// Prints each screen's elements in the order the accessibility tree has them, close to what
    /// VoiceOver reads when swiping right, and fails on any button without a spoken name.
    func testVoiceOverReading() {
        let screens: [(String, [String])] = [
            ("choice", []),
            ("list", ["-mimiTab", "list", "-mimiSwap", "tab", "-mimiServings", "2"]),
            ("compare", ["-mimiCompare", "miso-salmon-bowl"]),
            ("recipe", ["-mimiMeal", "black-bean-burrito-bowl"]),
            ("week", ["-mimiTab", "list", "-mimiListMode", "week"]),
        ]
        for (screen, args) in screens {
            let app = launch(args)
            Thread.sleep(forTimeInterval: 4)
            var unnamed = 0
            for line in app.debugDescription.split(separator: "\n") {
                let text = line.trimmingCharacters(in: .whitespaces)
                let kinds = ["Button", "StaticText", "Image", "Cell", "Switch", "Slider", "TextField", "SearchField", "Link"]
                guard let kind = kinds.first(where: { text.hasPrefix($0 + ",") }) else { continue }
                let label = text.range(of: "label: '").map { String(text[$0.upperBound...].prefix { $0 != "'" }) } ?? ""
                if kind == "Button" && label.isEmpty {
                    unnamed += 1
                    print("VO \(screen) | unnamed | \(text)")
                }
                if !label.isEmpty || kind == "Button" {
                    print("VO \(screen) | \(kind) | \(label.isEmpty ? "<no label>" : label)")
                }
            }
            XCTAssertEqual(unnamed, 0, "\(screen): \(unnamed) buttons VoiceOver can't name")
            app.terminate()
        }
    }
}
