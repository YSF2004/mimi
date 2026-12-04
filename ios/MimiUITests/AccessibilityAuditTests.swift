import XCTest

/// Apple's automated accessibility audit (the same checks as Accessibility Inspector) on each
/// main screen, opened with the app's debug launch options. Every issue is printed as an
/// "AUDIT" line, then the test fails if there were any. Run with `ios/verify/shoot.sh audit`.
final class AccessibilityAuditTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    private func audit(_ screen: String, _ args: [String], wait: TimeInterval = 5) throws {
        let app = XCUIApplication()
        app.launchArguments = ["-mimiSkipOnboarding", "YES", "-mimiMute", "YES"] + args
        app.launch()
        Thread.sleep(forTimeInterval: wait)
        var issues: [String] = []
        // Text size is capped at Accessibility 3 on purpose (MimiApp), so the Dynamic Type check
        // flags every label for not growing past it; that one is left out.
        try app.performAccessibilityAudit(for: .all.subtracting(.dynamicType)) { issue in
            let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' '\($0.identifier)'" } ?? "-"
            issues.append("AUDIT \(screen) | \(issue.auditType) | \(issue.compactDescription) | \(element)")
            return true
        }
        issues.forEach { print($0) }
        XCTAssertTrue(issues.isEmpty, "\(screen): \(issues.count) accessibility issues")
        app.terminate()
    }

    func testTonight() throws { try audit("tonight", []) }
    func testBrowse() throws { try audit("browse", ["-mimiTab", "browse"]) }
    func testRecipe() throws { try audit("recipe", ["-mimiMeal", "black-bean-burrito-bowl"]) }
    func testCompare() throws { try audit("compare", ["-mimiCompare", "miso-salmon-bowl"]) }
    func testList() throws { try audit("list", ["-mimiSwap", "tab", "-mimiCheck", "2"]) }
    func testWeek() throws { try audit("week", ["-mimiTab", "list", "-mimiListMode", "week"]) }
    func testPantry() throws { try audit("pantry", ["-mimiTab", "list", "-mimiListMode", "pantry"]) }
    func testCook() throws { try audit("cook", ["-mimiCook", "miso-salmon-bowl"]) }
    func testMonth() throws { try audit("month", ["-mimiSheet", "month"]) }
    func testOnboarding() throws { try audit("onboarding", ["-mimiOnboarding", "YES"]) }
}
