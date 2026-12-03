import XCTest
@testable import MimiCore

final class GoalTests: XCTestCase {
    func testPickerOrderAndLabels() {
        XCTAssertEqual(Goal.allCases, [.protein, .budget, .speed])
        XCTAssertEqual(Goal.allCases.map(\.label), ["Protein", "Budget", "Speed"])
        XCTAssertEqual(Set(Goal.allCases.map(\.summary)).count, Goal.allCases.count)
    }

    /// The app persists the goal by raw value; renaming one would silently reset users' choice.
    func testCodableRawValuesAreStable() throws {
        let data = try JSONEncoder().encode(Goal.allCases)
        XCTAssertEqual(String(decoding: data, as: UTF8.self), #"["protein","budget","speed"]"#)
        XCTAssertEqual(try JSONDecoder().decode([Goal].self, from: data), Goal.allCases)
    }
}

final class GoalCopyTests: XCTestCase {
    func testRuleAndExplanationStateTheRealThreshold() {
        for goal in Goal.allCases {
            XCTAssertTrue(goal.swapRule.contains("\(minimumProteinRetainedPct)%+"), "\(goal)")
            XCTAssertTrue(goal.swapExplanation.contains("at least \(minimumProteinRetainedPct)%"), "\(goal)")
        }
    }

    func testCopyReadsAsExpected() {
        XCTAssertEqual(Goal.budget.swapRule, "Biggest saving, among cheaper meals that keep 70%+ of the protein.")
        XCTAssertEqual(
            Goal.speed.swapExplanation,
            "Mimi only suggests a meal that costs less and keeps at least 70% of the protein. "
                + "Your goal is speed, so of those it picks the fastest one to make."
        )
    }
}
