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

    func testSeedsAtLeast8UniqueMeals() {
        XCTAssertGreaterThanOrEqual(Fixtures.meals.count, 8)
        XCTAssertEqual(Set(Fixtures.meals.map(\.id)).count, Fixtures.meals.count)
    }

    func testEveryMealHasAPhotoInTheAssetCatalog() throws {
        // Tests/MimiCoreTests -> MimiCore -> ios
        let catalog = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Mimi/Resources/Assets.xcassets")
        for meal in Fixtures.meals {
            guard case .asset(let name) = meal.photo else {
                XCTFail("\(meal.name) has no photo")
                continue
            }
            let imageSet = catalog.appendingPathComponent("\(name).imageset/Contents.json").path
            XCTAssertTrue(FileManager.default.fileExists(atPath: imageSet), "\(name) is missing from the asset catalog")
        }
    }

    func testSeedsAtLeast50MealsAcrossEveryCraving() {
        XCTAssertGreaterThanOrEqual(Fixtures.meals.count, 50)
        for craving in Craving.allCases where craving != .other {
            let family = Fixtures.meals.filter { $0.craving == craving }
            XCTAssertGreaterThanOrEqual(family.count, 2, "\(craving) needs a swap partner")
            XCTAssertTrue(
                family.contains { rankSwaps(for: $0, among: Fixtures.meals) != nil },
                "\(craving) has no meal with a valid swap"
            )
        }
    }

    func testEveryIngredientHasAnAisle() {
        for item in Fixtures.meals.flatMap(\.ingredients) {
            XCTAssertNotEqual(aisleFor(item.name), .other, "\(item.name) has no aisle")
        }
    }

    func testFeaturedMealSwapsToTheSesameTofuBowl() throws {
        let salmon = try XCTUnwrap(Fixtures.meals.first { $0.id == Fixtures.featuredMealId })
        XCTAssertEqual(rankSwaps(for: salmon, among: Fixtures.meals)?.id, "sesame-tofu-bowl")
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
