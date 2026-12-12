import XCTest
@testable import MimiCore

final class PreferencesTests: XCTestCase {
    private func meal(_ id: String) -> Meal { Fixtures.meals.first { $0.id == id }! }

    func testEachGoalPicksItsOwnWinnerWithinTheProteinFloor() {
        let original = meal("miso-salmon-bowl") // 32g, 25 min
        XCTAssertEqual(rankSwaps(for: original, among: Fixtures.meals, goal: .budget)?.id, "sesame-tofu-bowl")
        XCTAssertEqual(rankSwaps(for: original, among: Fixtures.meals, goal: .protein)?.id, "ahi-poke-bowl")
        XCTAssertEqual(rankSwaps(for: original, among: Fixtures.meals, goal: .speed)?.id, "spicy-tuna-poke")

        for goal in Goal.allCases {
            let swap = rankSwaps(for: original, among: Fixtures.meals, goal: goal)!
            let c = compareMeals(original, swap)
            XCTAssertGreaterThanOrEqual(c.proteinRetainedPct, 70, "\(goal)")
            XCTAssertGreaterThan(c.priceSavingsCents, 0, "\(goal)")
        }
    }

    func testFoodGroupsMatchIngredients() {
        XCTAssertTrue(FoodGroup.fishSeafood.appears(in: meal("miso-salmon-bowl")))
        XCTAssertTrue(FoodGroup.dairy.appears(in: meal("greek-chicken-salad")))
        XCTAssertTrue(FoodGroup.poultry.appears(in: meal("turkey-chili")))
        XCTAssertFalse(FoodGroup.redMeatPork.appears(in: meal("sesame-tofu-bowl")))
    }

    func testSkippedFoodsAreNeverPicked() {
        let prefs = Preferences(goal: .budget, skips: [.fishSeafood, .dairy])
        let picks = pickableMeals(Fixtures.meals, preferences: prefs)
        XCTAssertFalse(picks.isEmpty)
        for meal in picks { XCTAssertTrue(prefs.allows(meal), meal.name) }
    }

    func testNewMealsLandInTheRightFoodGroups() {
        XCTAssertTrue(FoodGroup.redMeatPork.appears(in: meal("classic-cheeseburger")))
        XCTAssertTrue(FoodGroup.dairy.appears(in: meal("classic-cheeseburger")))
        XCTAssertTrue(FoodGroup.fishSeafood.appears(in: meal("thai-green-shrimp-curry")))
        XCTAssertTrue(FoodGroup.fishSeafood.appears(in: meal("tuna-white-bean-pasta")))
        XCTAssertTrue(FoodGroup.poultry.appears(in: meal("chicken-noodle-soup")))
        XCTAssertTrue(FoodGroup.eggs.appears(in: meal("grilled-chicken-burger")), "mayo is made with egg")
        XCTAssertTrue(FoodGroup.dairy.appears(in: meal("chicken-pesto-pasta")), "pesto is made with parmesan")
        XCTAssertFalse(FoodGroup.allCases.contains { $0.appears(in: meal("red-lentil-dal")) })
    }

    func testRepositoryHonoursPreferences() async throws {
        let repo = LocalMealRepository(latency: .zero)
        let swap = try await repo.bestSwap(for: meal("turkey-chili"), preferences: Preferences(goal: .protein))
        // White chicken chili: chicken breast at the BLS price, 55 g protein.
        XCTAssertEqual(swap?.id, "white-chicken-chili")
    }

    func testPreferencesRoundTripThroughJSON() throws {
        let prefs = Preferences(goal: .protein, skips: [.eggs, .poultry])
        let decoded = try JSONDecoder().decode(Preferences.self, from: JSONEncoder().encode(prefs))
        XCTAssertEqual(decoded, prefs)
    }
}
