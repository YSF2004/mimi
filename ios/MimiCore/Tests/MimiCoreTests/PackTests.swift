import XCTest
@testable import MimiCore

final class PackTests: XCTestCase {
    private func row(_ name: String, _ quantity: Double, _ unit: String, cents: Int) -> GroceryRow {
        GroceryRow(id: name, name: name, unit: unit, quantity: quantity, priceCents: cents, aisle: .pantry, priceSource: .sample)
    }

    func testEveryIngredientHasAPack() {
        let names = Set(Fixtures.meals.flatMap { $0.ingredients.map(\.name) })
        let missing = names.filter { Packs.byName[$0] == nil }.sorted()
        XCTAssertEqual(missing, [], "No pack size for: \(missing)")
    }

    func testEachIngredientIsPricedOnOneBasis() {
        // A pack is stated on the price's basis (cooked rice in cooked grams), so every use of
        // an ingredient must share one unit and one yield.
        var seen: [String: (String, Double)] = [:]
        for ingredient in Fixtures.meals.flatMap(\.ingredients) {
            if let (unit, yield) = seen[ingredient.name] {
                XCTAssertEqual(unit, ingredient.unit, ingredient.name)
                XCTAssertEqual(yield, ingredient.purchaseYield, ingredient.name)
            }
            seen[ingredient.name] = (ingredient.unit, ingredient.purchaseYield)
        }
    }

    func testJustOverAPackIsStillOnePack() {
        // Two servings of tofu are 400 g; a 14 oz block is 397 g.
        let plan = packPlan(for: row("Firm tofu", 400, "g", cents: 200))!
        XCTAssertEqual(plan.count, 1)
        XCTAssertEqual(plan.text(needed: 400), "1 block (14 oz)")
        XCTAssertEqual(plan.cents, 200, "Never less than what the recipe uses")
    }

    func testWholePacksCostMoreThanTheShareUsed() {
        // 2 eggs at 30¢ each: you buy the dozen.
        let eggs = packPlan(for: row("Eggs", 2, "", cents: 60))!
        XCTAssertEqual(eggs.count, 1)
        XCTAssertEqual(eggs.cents, 360)
        XCTAssertEqual(eggs.leftover, 10)
        XCTAssertEqual(eggs.text(needed: 2), "1 dozen")

        // Half an avocado: one avocado.
        let avocado = packPlan(for: row("Avocado", 0.5, "", cents: 75))!
        XCTAssertEqual(avocado.cents, 150)
        XCTAssertEqual(avocado.text(needed: 0.5), "1 avocado")
    }

    func testLoosePiecesPluralize() {
        let onions = packPlan(for: row("Onion", 200, "g", cents: 40))!
        XCTAssertEqual(onions.count, 2)
        XCTAssertEqual(onions.text(needed: 200), "2 onions")
        XCTAssertEqual(onions.leftover, 100, accuracy: 0.001)
        XCTAssertEqual(onions.leftoverShare, 1.0 / 3, accuracy: 0.001)
    }

    func testCounterItemsAreCutToTheAmount() {
        let salmon = packPlan(for: row("Salmon fillet", 300, "g", cents: 690))!
        XCTAssertEqual(salmon.count, 0)
        XCTAssertEqual(salmon.cents, 690)
        XCTAssertEqual(salmon.leftover, 0)
        XCTAssertEqual(salmon.text(needed: 300), "about 11 oz at the counter")
    }

    func testRiceBagIsInCookedGrams() {
        let rice = packPlan(for: row("Cooked rice", 360, "g", cents: 40))!
        XCTAssertEqual(rice.count, 1)
        XCTAssertEqual(rice.text(needed: 360), "1 bag (2 lb, dry)")
        XCTAssertEqual(rice.pack.amount, 2 * 453.592 * 2.6, accuracy: 0.01)
    }

    func testCheckoutAddsWholePacks() {
        let rows = [
            row("Eggs", 2, "", cents: 60),
            row("Salmon fillet", 300, "g", cents: 690),
            row("Mystery spice", 1, "tsp", cents: 25),
        ]
        let total = checkout(rows)
        XCTAssertEqual(total.usedCents, 775)
        XCTAssertEqual(total.registerCents, 360 + 690 + 25, "Unknown packs count at what they use")
        XCTAssertEqual(total.leftoverCents, 300)
    }

    func testRegisterIsNeverBelowWhatIsUsed() {
        for meal in Fixtures.meals {
            let list = buildList([meal], servings: 2)
            let total = checkout(list.rows)
            XCTAssertGreaterThanOrEqual(total.registerCents, total.usedCents, meal.name)
            for row in list.rows {
                let plan = packPlan(for: row)!
                XCTAssertGreaterThanOrEqual(Double(plan.count) * plan.pack.amount + 0.01, plan.pack.kind == .byWeight ? 0 : row.quantity * 0.99, row.name)
            }
        }
    }

    func testListSourceLabelNamesEverySourceInPlainWords() {
        let rows = [
            GroceryRow(id: "a", name: "Eggs", unit: "", quantity: 2, priceCents: 60, aisle: .dairyEggs, priceSource: .usAverage(seriesId: "APU0000708111")),
            GroceryRow(id: "b", name: "Feta", unit: "g", quantity: 40, priceCents: 80, aisle: .dairyEggs, priceSource: .store(name: "Feta", region: .west)),
            GroceryRow(id: "c", name: "Tzatziki", unit: "tbsp", quantity: 2, priceCents: 40, aisle: .dairyEggs, priceSource: .sample),
        ]
        let label = priceSourceLine(rows: rows)
        XCTAssertTrue(label.hasPrefix("Estimated from store prices, US averages and samples, "), label)
        XCTAssertFalse(label.contains("–"), label)
        XCTAssertEqual(priceSourceLine(rows: [rows[2]]), "Estimated from samples, \(samplePriceMonth)")
    }

    func testShopperWeights() {
        XCTAssertEqual(Format.weight(grams: 5), "1 oz")
        XCTAssertEqual(Format.weight(grams: 300), "11 oz")
        XCTAssertEqual(Format.weight(grams: 680), "1.5 lb")
    }
}
