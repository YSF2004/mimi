import XCTest
@testable import MimiCore

/// "Same craving, smarter version": a swap never leaves the meal's craving family.
final class CravingTests: XCTestCase {
    private func meal(_ id: String) -> Meal { Fixtures.meals.first { $0.id == id }! }

    func testEverySwapStaysInTheSameCraving() {
        for goal in Goal.allCases {
            for pair in swapPairs(Fixtures.meals, preferences: Preferences(goal: goal)) {
                XCTAssertEqual(pair.original.craving, pair.swap.craving, "\(goal): \(pair.original.name) -> \(pair.swap.name)")
            }
        }
    }

    func testHeadlineSwapsUnderSaveTheMost() {
        // With real store prices, Greek chicken salad (US-average chicken breast) is already the
        // cheapest way to eat that craving at that protein, so it has no swap. That's the honest answer.
        let expected: [String: String?] = [
            "miso-salmon-bowl": "sesame-tofu-bowl",
            "chicken-fajita-bowl": "black-bean-tacos",
            "turkey-chili": "three-bean-chili",
            "greek-chicken-salad": nil,
            "shrimp-stir-fry": "egg-fried-rice",
            "beef-steak-bowl": "chimichurri-chicken-bowl",
            "classic-cheeseburger": "black-bean-burger",
            "spaghetti-bolognese": "broccoli-white-bean-pasta",
            "butter-chicken": "red-lentil-dal",
            "steak-and-eggs": "breakfast-burrito",
            "chicken-tortilla-soup": "chicken-noodle-soup",
        ]
        for (original, swap) in expected {
            XCTAssertEqual(rankSwaps(for: meal(original), among: Fixtures.meals)?.id, swap, original)
        }
    }

    func testNoCrossCravingSwapEvenWhenItWouldSaveMore() {
        // Red lentil stew is cheaper than the fajita bowl's swap but is a different craving.
        XCTAssertNotEqual(rankSwaps(for: meal("chicken-fajita-bowl"), among: Fixtures.meals)?.craving, .chiliStew)
    }

    func testEveryMealHasARealCraving() {
        XCTAssertTrue(Fixtures.meals.allSatisfy { $0.craving != .other })
    }
}
