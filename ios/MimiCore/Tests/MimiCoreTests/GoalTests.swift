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
