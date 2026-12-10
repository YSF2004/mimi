import XCTest

/// Apple's automated accessibility audit (the same checks as Accessibility Inspector) on each
/// main screen, opened with the app's debug launch options. Run with `ios/verify/shoot.sh audit`.
///
/// Tap areas, labels, traits and element detection are reliable: those print as AUDIT lines and
/// fail the test. Contrast and clipped text are measured from pixels and misfire on Mimi's paper
/// texture, photos, text under the floating action bar and labels shrunk to fit, so those print
/// as REVIEW lines to check by eye against a screenshot, without failing.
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
            // Label, kind and place, so an issue can be found on screen without guessing.
            let element = issue.element.map { "'\($0.label)' \($0.elementType.rawValue) at \(Int($0.frame.minX)),\(Int($0.frame.minY)) \(Int($0.frame.width))x\(Int($0.frame.height))" } ?? "-"
            if issue.auditType == .contrast || issue.auditType == .textClipped {
                print("REVIEW \(screen) | \(issue.compactDescription) | \(element)")
            } else {
                issues.append("AUDIT \(screen) | \(issue.compactDescription) | \(element)")
            }
            return true
        }
        issues.forEach { print($0) }
        XCTAssertTrue(issues.isEmpty, "\(screen): \(issues.count) accessibility issues")
        app.terminate()
    }

    func testTonight() throws { try audit("tonight", []) }
    func testBrowse() throws { try audit("browse", ["-mimiTab", "browse"]) }
    func testRecipe() throws { try audit("recipe", ["-mimiMeal", "black-bean-burrito-bowl"]) }
    func testList() throws { try audit("list", ["-mimiSwap", "tab", "-mimiCheck", "2"]) }
    func testCook() throws { try audit("cook", ["-mimiCook", "miso-salmon-bowl"]) }
    func testOnboarding() throws { try audit("onboarding", ["-mimiOnboarding", "YES"]) }
}
