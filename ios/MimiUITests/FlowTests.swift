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

        XCTAssertTrue(app.descendants(matching: .any)["\(name) is in this week"].waitForExistence(timeout: 3), "The add button didn't turn into 'in this week'")
        let see = app.buttons["See this week’s list"]
        XCTAssertTrue(see.waitForExistence(timeout: 3), "No way to the week list")
        see.tap()

        XCTAssertTrue(app.buttons["Remove \(name) from this week"].waitForExistence(timeout: 3), "\(name) isn't on the week list")
        XCTAssertTrue(app.buttons["Cook \(name)"].exists, "The week list didn't open")
        let register = app.staticTexts["Estimated at the register"].exists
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
