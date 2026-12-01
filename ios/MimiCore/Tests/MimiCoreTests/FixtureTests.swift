import XCTest
@testable import MimiCore

/// The seeded data must be internally consistent, or the app would show
/// a grocery total that disagrees with the meal's own price.
final class FixtureTests: XCTestCase {
    func testEachMealPriceEqualsItsIngredientPrices() {
        for meal in Fixtures.meals {
            let sum = meal.ingredients.reduce(0) { $0 + $1.priceCentsPerServing }
            XCTAssertEqual(sum, meal.priceCentsPerServing, "\(meal.name) ingredients sum to \(sum), not \(meal.priceCentsPerServing)")
        }
    }

    func testSeedsBetween8And12UniqueMeals() {
        XCTAssertTrue((8...12).contains(Fixtures.meals.count))
        XCTAssertEqual(Set(Fixtures.meals.map(\.id)).count, Fixtures.meals.count)
    }

    func testFeaturedMealSwapDependsOnGoal() throws {
        let salmon = try XCTUnwrap(Fixtures.meals.first { $0.id == Fixtures.featuredMealId })
        // Turkey chili keeps 94% of the protein; tofu saves the most ($1.90); shrimp is 7 min faster.
        XCTAssertEqual(rankSwaps(for: salmon, among: Fixtures.meals, goal: .protein)?.id, "turkey-chili")
        XCTAssertEqual(rankSwaps(for: salmon, among: Fixtures.meals, goal: .budget)?.id, "sesame-tofu-bowl")
        XCTAssertEqual(rankSwaps(for: salmon, among: Fixtures.meals, goal: .speed)?.id, "shrimp-stir-fry")
    }

    func testRepositoryServesFixtures() async throws {
        let repo = LocalMealRepository(latency: .zero)
        let all = try await repo.all()
        XCTAssertEqual(all.count, Fixtures.meals.count)
        let featured = try await repo.featured()
        XCTAssertEqual(featured?.id, Fixtures.featuredMealId)
        let missing = try await repo.meal(id: "nope")
        XCTAssertNil(missing)
    }
}
