import XCTest
@testable import MimiCore

final class LeftoverTests: XCTestCase {
    private func row(_ name: String, _ quantity: Double, _ unit: String, cents: Int) -> GroceryRow {
        GroceryRow(id: groceryKey(name, unit), name: name, unit: unit, quantity: quantity, priceCents: cents, aisle: .pantry, priceSource: .sample)
    }

    private func meal(_ id: String, price: Int = 300, _ ingredients: [Ingredient]) -> Meal {
        Meal(
            id: id, name: id, description: "", photo: Fixtures.meals[0].photo, tags: [],
            timeMinutes: 20, proteinG: 20, kcal: 500, priceCentsPerServing: price,
            ingredients: ingredients, note: ""
        )
    }

    func testWholePacksLeaveTheRestBehind() {
        // 400 g of tofu from a 14 oz block leaves nothing; 2 eggs leave 10.
        let left = leftovers([row("Firm tofu", 380, "g", cents: 190), row("Eggs", 2, "", cents: 60), row("Salmon fillet", 300, "g", cents: 700)])
        XCTAssertEqual(left.map(\.name), ["Firm tofu", "Eggs"])
        XCTAssertEqual(left[1].amount, 10)
        XCTAssertEqual(left[1].cents, 300)
    }

    func testCounterItemsLeaveNothing() {
        XCTAssertTrue(leftovers([row("Salmon fillet", 300, "g", cents: 700)]).isEmpty)
    }

    func testPicksTheDinnerThatUsesTheMostOfWhatsLeft() {
        let rows = [row("Eggs", 2, "", cents: 60), row("Onion", 50, "g", cents: 10)]
        let omelet = meal("omelet", [Ingredient(id: "e", name: "Eggs", quantityPerServing: 3, unit: "", priceCentsPerServing: 90)])
        let soup = meal("soup", [Ingredient(id: "o", name: "Onion", quantityPerServing: 100, unit: "g", priceCentsPerServing: 20)])
        let picks = dinnersForLeftovers(rows, among: [soup, omelet], servings: 2, minimumCents: 1)
        XCTAssertEqual(picks.map(\.meal.id), ["omelet", "soup"])
        // 6 eggs at 30¢ each.
        XCTAssertEqual(picks[0].usedCents, 180)
        XCTAssertEqual(picks[0].uses, ["Eggs"])
    }

    func testNeverCountsMoreThanIsLeft() {
        // 10 eggs left; a dinner wanting 12 can only use 10.
        let rows = [row("Eggs", 2, "", cents: 60)]
        let big = meal("big", [Ingredient(id: "e", name: "Eggs", quantityPerServing: 6, unit: "", priceCentsPerServing: 180)])
        XCTAssertEqual(dinnersForLeftovers(rows, among: [big], servings: 2).first?.usedCents, 300)
    }

    func testSkipsExcludedAndTrivialDinners() {
        let rows = [row("Eggs", 2, "", cents: 60)]
        let omelet = meal("omelet", [Ingredient(id: "e", name: "Eggs", quantityPerServing: 3, unit: "", priceCentsPerServing: 90)])
        let dab = meal("dab", [Ingredient(id: "e", name: "Eggs", quantityPerServing: 1, unit: "", priceCentsPerServing: 30)])
        XCTAssertTrue(dinnersForLeftovers(rows, among: [omelet], servings: 2, excluding: ["omelet"]).isEmpty)
        // One egg a serving is 60¢ of leftovers: under the default dollar.
        XCTAssertTrue(dinnersForLeftovers(rows, among: [dab], servings: 2).isEmpty)
    }

    func testRealDinnersFindAUseForTheirLeftovers() {
        let fajitas = Fixtures.meals.first { $0.name == "Chicken fajita bowl" }!
        let rows = buildList([fajitas], servings: 2).rows
        let picks = dinnersForLeftovers(rows, among: Fixtures.meals, servings: 2, excluding: [fajitas.id])
        XCTAssertFalse(picks.isEmpty)
        XCTAssertEqual(picks.first?.uses.first, "Chicken breast", "The most valuable leftover leads")
        XCTAssertLessThanOrEqual(picks.first!.usedCents, checkout(rows).leftoverCents)
    }

    func testADifferentCravingWinsWhenClose() {
        let rows = [row("Eggs", 2, "", cents: 60)]
        let eggs = Ingredient(id: "e", name: "Eggs", quantityPerServing: 3, unit: "", priceCentsPerServing: 90)
        let omelet = Meal(id: "omelet", name: "omelet", description: "", photo: Fixtures.meals[0].photo, tags: [],
                          timeMinutes: 10, proteinG: 20, kcal: 400, priceCentsPerServing: 200,
                          ingredients: [eggs], note: "", craving: .breakfast)
        // Uses a little less (5 eggs a serving would be more), but it's dinner, not breakfast.
        let friedRice = Meal(id: "fried-rice", name: "fried rice", description: "", photo: Fixtures.meals[0].photo, tags: [],
                             timeMinutes: 15, proteinG: 20, kcal: 500, priceCentsPerServing: 250,
                             ingredients: [Ingredient(id: "e2", name: "Eggs", quantityPerServing: 2.5, unit: "", priceCentsPerServing: 75)],
                             note: "", craving: .wok)
        let plain = dinnersForLeftovers(rows, among: [omelet, friedRice], servings: 2)
        XCTAssertEqual(plain.first?.meal.id, "omelet")
        let varied = dinnersForLeftovers(rows, among: [omelet, friedRice], servings: 2, avoiding: [.breakfast])
        XCTAssertEqual(varied.first?.meal.id, "fried-rice")
    }

    func testPhrase() {
        XCTAssertEqual(leftoverPhrase(["Firm tofu"]), "firm tofu")
        XCTAssertEqual(leftoverPhrase(["Firm tofu", "Cooked rice"]), "firm tofu and cooked rice")
        XCTAssertEqual(leftoverPhrase(["A", "B", "C"]), "a, b and c")
    }
}
