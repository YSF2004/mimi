import XCTest
@testable import MimiCore

func meal(
    _ id: String = "m", proteinG: Double = 30, timeMinutes: Int = 20, priceCents: Int = 500,
    ingredients: [Ingredient] = []
) -> Meal {
    Meal(
        id: id, name: id, description: "", photo: .gradient(fromHex: 0, toHex: 0), tags: [],
        timeMinutes: timeMinutes, proteinG: proteinG, kcal: 500, priceCentsPerServing: priceCents,
        ingredients: ingredients, note: "", priceSource: ""
    )
}

final class CompareMealsTests: XCTestCase {
    func testSampleNumbersGive75PercentProteinAnd39PercentSaved() {
        let salmon = meal("salmon", proteinG: 32, timeMinutes: 25, priceCents: 485)
        let tofu = meal("tofu", proteinG: 24, timeMinutes: 30, priceCents: 295)

        let result = compareMeals(salmon, tofu)

        XCTAssertEqual(result.proteinRetainedPct, 75)
        XCTAssertEqual(result.priceSavingsPct, 39)
        XCTAssertEqual(result.priceSavingsCents, 190)
        XCTAssertEqual(result.extraMinutes, 5)
    }

    func testNegativeSavingWhenSwapCostsMore() {
        let result = compareMeals(meal(proteinG: 20, priceCents: 400), meal(proteinG: 20, priceCents: 500))
        XCTAssertEqual(result.priceSavingsCents, -100)
        XCTAssertEqual(result.priceSavingsPct, -25)
    }

    func testProteinGainedAbove100Percent() {
        XCTAssertEqual(compareMeals(meal(proteinG: 20), meal(proteinG: 30)).proteinRetainedPct, 150)
    }
}

final class ScaleMealTests: XCTestCase {
    let tofuBowl = meal("tofu", proteinG: 24, priceCents: 295, ingredients: [
        Ingredient(id: "tofu", name: "Firm tofu", quantityPerServing: 200, unit: "g", priceCentsPerServing: 120),
        Ingredient(id: "rice", name: "Cooked rice", quantityPerServing: 180, unit: "g", priceCentsPerServing: 35),
    ])

    func testScalesLinearly() {
        let scaled = scaleMeal(tofuBowl, servings: 3)
        XCTAssertEqual(scaled.servings, 3)
        XCTAssertEqual(scaled.proteinG, 72)
        XCTAssertEqual(scaled.kcal, 1500)
        XCTAssertEqual(scaled.priceCents, 885)
        XCTAssertEqual(scaled.ingredients[0].quantity, 600)
        XCTAssertEqual(scaled.ingredients[0].priceCents, 360)
        XCTAssertEqual(scaled.ingredients[1].priceCents, 105)
    }

    func testServingsBelowOneCountAsOne() {
        XCTAssertEqual(scaleMeal(tofuBowl, servings: 0).servings, 1)
        XCTAssertEqual(scaleMeal(tofuBowl, servings: 0).priceCents, 295)
    }
}

final class BuildListTests: XCTestCase {
    let a = meal("a", ingredients: [
        Ingredient(id: "rice", name: "Cooked rice", quantityPerServing: 100, unit: "g", priceCentsPerServing: 100),
        Ingredient(id: "egg", name: "Eggs", quantityPerServing: 1, unit: "", priceCentsPerServing: 50),
    ])
    let b = meal("b", ingredients: [
        Ingredient(id: "rice-2", name: "Cooked Rice", quantityPerServing: 50, unit: "g", priceCentsPerServing: 50),
        Ingredient(id: "carrot", name: "Carrot", quantityPerServing: 40, unit: "g", priceCentsPerServing: 30),
    ])

    func testMergesSameIngredientCaseInsensitively() {
        let list = buildList([a, b], servings: 1)
        XCTAssertEqual(list.rows.count, 3)
        let rice = list.rows.first { $0.name.lowercased() == "cooked rice" }
        XCTAssertEqual(rice?.quantity, 150)
        XCTAssertEqual(rice?.priceCents, 150)
    }

    func testTotalIsSumOfRows() {
        let list = buildList([a, b], servings: 2)
        XCTAssertEqual(list.totalCents, list.rows.reduce(0) { $0 + $1.priceCents })
        XCTAssertEqual(list.totalCents, (150 + 80) * 2)
    }

    func testEmpty() {
        XCTAssertEqual(buildList([], servings: 2), GroceryList(rows: [], totalCents: 0))
    }
}

final class RankSwapsTests: XCTestCase {
    let original = meal("original", proteinG: 32, priceCents: 485)

    func testPicksTofuOverCheaperLowProteinOption() {
        let tofu = meal("sesame-tofu-bowl", proteinG: 24, priceCents: 295)
        let tooLow = meal("too-low", proteinG: 10, priceCents: 100)
        XCTAssertEqual(rankSwaps(for: original, among: [tofu, tooLow])?.id, "sesame-tofu-bowl")
    }

    func testNilWhenNothingKeeps70PercentProtein() {
        XCTAssertNil(rankSwaps(for: original, among: [meal("low", proteinG: 15, priceCents: 100)]))
    }

    func testNilWhenOnlyProteinSufficientCandidateCostsMore() {
        XCTAssertNil(rankSwaps(for: original, among: [meal("pricier", proteinG: 30, priceCents: 600)]))
    }

    // Three qualifying swaps, each best at one thing.
    let keepsProtein = meal("keeps-protein", proteinG: 30, timeMinutes: 30, priceCents: 450)
    let cheapest = meal("cheapest", proteinG: 25, timeMinutes: 25, priceCents: 300)
    let fastest = meal("fastest", proteinG: 24, timeMinutes: 10, priceCents: 400)
    var all: [Meal] { [keepsProtein, cheapest, fastest] }

    func testProteinGoalPrefersMostProteinKept() {
        XCTAssertEqual(rankSwaps(for: original, among: all, goal: .protein)?.id, "keeps-protein")
    }

    func testDefaultGoalIsProtein() {
        XCTAssertEqual(rankSwaps(for: original, among: all)?.id, "keeps-protein")
    }

    func testBudgetGoalPrefersBiggestSaving() {
        XCTAssertEqual(rankSwaps(for: original, among: all, goal: .budget)?.id, "cheapest")
    }

    func testSpeedGoalPrefersFastest() {
        XCTAssertEqual(rankSwaps(for: original, among: all, goal: .speed)?.id, "fastest")
    }

    func testEveryGoalKeepsTheProteinFloorAndPriceRule() {
        let fastButLowProtein = meal("fast-low", proteinG: 10, timeMinutes: 5, priceCents: 100)
        let fastButPricier = meal("fast-pricier", proteinG: 40, timeMinutes: 5, priceCents: 900)
        for goal in [Goal.protein, .budget, .speed] {
            XCTAssertEqual(
                rankSwaps(for: original, among: [fastButLowProtein, fastButPricier, cheapest], goal: goal)?.id,
                "cheapest", "goal \(goal)"
            )
        }
    }

    func testProteinTieBrokenByBiggerSaving() {
        let a = meal("a", proteinG: 30, priceCents: 450)
        let b = meal("b", proteinG: 30, priceCents: 400)
        XCTAssertEqual(rankSwaps(for: original, among: [a, b], goal: .protein)?.id, "b")
    }

    func testBudgetTieBrokenByMoreProtein() {
        let a = meal("a", proteinG: 25, priceCents: 300)
        let b = meal("b", proteinG: 28, priceCents: 300)
        XCTAssertEqual(rankSwaps(for: original, among: [a, b], goal: .budget)?.id, "b")
    }

    func testSpeedTieBrokenByBiggerSaving() {
        let a = meal("a", proteinG: 30, timeMinutes: 10, priceCents: 450)
        let b = meal("b", proteinG: 25, timeMinutes: 10, priceCents: 300)
        XCTAssertEqual(rankSwaps(for: original, among: [a, b], goal: .speed)?.id, "b")
    }

    func testFullTieKeepsCandidateOrder() {
        let a = meal("a", proteinG: 30, priceCents: 400)
        let b = meal("b", proteinG: 30, priceCents: 400)
        for goal in [Goal.protein, .budget, .speed] {
            XCTAssertEqual(rankSwaps(for: original, among: [a, b], goal: goal)?.id, "a", "goal \(goal)")
        }
    }

    func testNeverSuggestsTheMealItself() {
        for goal in [Goal.protein, .budget, .speed] {
            XCTAssertNil(rankSwaps(for: original, among: [original], goal: goal))
        }
    }
}

final class ScoreboardTests: XCTestCase {
    func testSampleRowsAreDerivedFromData() {
        let rows = scoreboardRows(
            meal("salmon", proteinG: 32, timeMinutes: 25, priceCents: 485),
            meal("tofu", proteinG: 24, timeMinutes: 30, priceCents: 295)
        )
        XCTAssertEqual(rows.map(\.kind), [.protein, .time, .price])

        XCTAssertEqual(rows[0].better, .original)
        XCTAssertEqual(rows[0].swapBar, 0.75)
        XCTAssertEqual(rows[0].delta, "75%")
        XCTAssertEqual(rows[0].deltaCaption, "protein kept")

        XCTAssertEqual(rows[1].better, .original)
        XCTAssertEqual(rows[1].originalBar, 0.833)
        XCTAssertEqual(rows[1].delta, "+5 min")

        XCTAssertEqual(rows[2].better, .swap)
        XCTAssertEqual(rows[2].originalValue, "$4.85")
        XCTAssertEqual(rows[2].swapValue, "$2.95")
        XCTAssertEqual(rows[2].swapBar, 0.608)
        XCTAssertEqual(rows[2].delta, "39%")
        XCTAssertEqual(rows[2].deltaCaption, "cheaper")
    }

    func testFasterSwapReadsFaster() {
        let time = scoreboardRows(meal(timeMinutes: 20), meal(timeMinutes: 15))[1]
        XCTAssertEqual(time.better, .swap)
        XCTAssertEqual(time.delta, "−5 min")
        XCTAssertEqual(time.deltaCaption, "faster")
    }

    func testEqualValuesTie() {
        let time = scoreboardRows(meal(timeMinutes: 20), meal(timeMinutes: 20))[1]
        XCTAssertEqual(time.better, .tie)
        XCTAssertEqual(time.delta, "Same")
    }
}

final class FormatTests: XCTestCase {
    func testMoney() {
        XCTAssertEqual(Format.money(485), "$4.85")
        XCTAssertEqual(Format.money(5), "$0.05")
        XCTAssertEqual(Format.money(1200), "$12.00")
        XCTAssertEqual(Format.money(-100), "-$1.00")
    }

    func testQuantity() {
        XCTAssertEqual(Format.quantity(300, unit: "g"), "300g")
        XCTAssertEqual(Format.quantity(0.5, unit: ""), "0.5")
        XCTAssertEqual(Format.quantity(2, unit: "cloves"), "2 cloves")
        XCTAssertEqual(Format.quantity(1.25, unit: "tbsp"), "1.25tbsp")
    }
}
