import XCTest
@testable import MimiCore

final class PantryTests: XCTestCase {
    private func meal(_ id: String) -> Meal { Fixtures.meals.first { $0.id == id }! }

    private func dish(_ id: String, cents: Int, protein: Double, _ ingredients: [String]) -> Meal {
        let each = cents / ingredients.count
        let items = ingredients.enumerated().map { i, name in
            Ingredient(id: "\(id)-\(i)", name: name, quantityPerServing: 100, unit: "g",
                       priceCentsPerServing: i == 0 ? cents - each * (ingredients.count - 1) : each)
        }
        return Meal(id: id, name: id, description: "", photo: .gradient(fromHex: 0, toHex: 0), tags: [],
                    timeMinutes: 20, proteinG: protein, kcal: 400, ingredients: items, note: "", craving: .curry)
    }

    func testCommonStaplesAreRealIngredients() {
        let names = Set(Fixtures.meals.flatMap(\.ingredients).map { UserPrices.key($0.name) })
        for staple in Pantry.commonStaples {
            XCTAssertTrue(names.contains(UserPrices.key(staple)), "\(staple) isn't in any meal")
        }
    }

    func testPantryIsCaseInsensitiveAndToggles() {
        var pantry = Pantry()
        pantry.set("Cooked rice", true)
        XCTAssertTrue(pantry.has("cooked rice "))
        pantry.toggle("COOKED RICE")
        XCTAssertTrue(pantry.isEmpty)
    }

    func testListSplitsIntoToBuyAndAtHome() {
        let list = buildList([meal("egg-fried-rice")], servings: 2)
        var pantry = Pantry()
        pantry.set("Cooked rice", true)
        let eggs = list.rows.first { $0.name == "Eggs" }!
        let split = splitList(list, haveRowIds: [eggs.id], pantry: pantry)
        XCTAssertEqual(Set(split.atHome.map(\.name)), ["Cooked rice", "Eggs"])
        XCTAssertEqual(split.toBuy.count + split.atHome.count, list.rows.count)
        XCTAssertEqual(split.toBuyCents + split.atHomeCents, list.totalCents, "nothing lost, only moved")
    }

    func testCoverageCountsPantryIngredients() {
        var pantry = Pantry()
        pantry.set("Cooked rice", true)
        pantry.set("Soy sauce", true)
        let c = pantryCoverage(meal("egg-fried-rice"), pantry)
        XCTAssertEqual(c.have, 2)
        XCTAssertEqual(c.total, meal("egg-fried-rice").ingredients.count)
    }

    func testPantryBreaksCloseCallsOnly() {
        let original = dish("original", cents: 500, protein: 30, ["Chicken thigh", "Cream"])
        let cheaper = dish("cheaper", cents: 290, protein: 28, ["Firm tofu", "Coconut milk"])   // saves 210
        let usesRice = dish("uses-rice", cents: 300, protein: 28, ["Chickpeas", "Cooked rice"]) // saves 200, same band
        let farCheaper = dish("far-cheaper", cents: 200, protein: 28, ["Red lentils", "Tomato"]) // saves 300
        var rice = Pantry()
        rice.set("Cooked rice", true)

        XCTAssertEqual(rankSwaps(for: original, among: [cheaper, usesRice], goal: .budget)?.id, "cheaper")
        XCTAssertEqual(rankSwaps(for: original, among: [cheaper, usesRice], goal: .budget, pantry: rice)?.id, "uses-rice",
                       "10¢ apart: the one using what you have wins")
        XCTAssertEqual(rankSwaps(for: original, among: [farCheaper, usesRice], goal: .budget, pantry: rice)?.id, "far-cheaper",
                       "a much bigger saving still wins")
    }

    func testEmptyPantryChangesNoHeadlineSwap() {
        for goal in Goal.allCases {
            for m in Fixtures.meals {
                XCTAssertEqual(
                    rankSwaps(for: m, among: Fixtures.meals, goal: goal, pantry: Pantry())?.id,
                    rankSwaps(for: m, among: Fixtures.meals, goal: goal)?.id
                )
            }
        }
        XCTAssertEqual(rankSwaps(for: meal("miso-salmon-bowl"), among: Fixtures.meals)?.id, "sesame-tofu-bowl")
    }
}
