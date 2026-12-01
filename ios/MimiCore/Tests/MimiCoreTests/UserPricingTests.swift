import XCTest
@testable import MimiCore

final class UserPricingTests: XCTestCase {
    private func meal(_ id: String, _ prices: UserPrices = UserPrices()) -> Meal {
        applyingUserPrices(Fixtures.meals, prices).first { $0.id == id }!
    }

    func testShelfPriceBecomesAServingPrice() {
        var prices = UserPrices()
        prices["Eggs"] = UserPrice(cents: 360, amount: 1, unit: .dozen)
        prices["chicken breast "] = UserPrice(cents: 599, amount: 1, unit: .lb)

        let fajita = meal("chicken-fajita-bowl", prices)
        let chicken = fajita.ingredients.first { $0.name == "Chicken breast" }!
        XCTAssertEqual(chicken.priceCentsPerServing, 238, "180g at $5.99/lb")
        XCTAssertEqual(chicken.priceSource, .yours)
        XCTAssertEqual(fajita.priceCentsPerServing, fajita.ingredients.reduce(0) { $0 + $1.priceCentsPerServing })
        XCTAssertTrue(fajita.priceSource.hasPrefix("Your prices + "))

        let eggs = meal("egg-fried-rice", prices).ingredients.first { $0.name == "Eggs" }!
        XCTAssertEqual(eggs.priceCentsPerServing, 60, "2 eggs at $3.60 a dozen")
    }

    func testDryPricesAccountForCookedWeight() {
        var prices = UserPrices()
        prices["Cooked rice"] = UserPrice(cents: 200, amount: 1, unit: .lb)
        let rice = meal("miso-salmon-bowl", prices).ingredients.first { $0.name == "Cooked rice" }!
        // 180g cooked is about 69g dry; 69g of a $2.00 lb is 31¢.
        XCTAssertEqual(rice.priceCentsPerServing, 31)
    }

    func testPricesInTheWrongKindOfUnitAreIgnored() {
        var prices = UserPrices()
        prices["Eggs"] = UserPrice(cents: 500, amount: 1, unit: .lb)
        let eggs = meal("egg-fried-rice", prices).ingredients.first { $0.name == "Eggs" }!
        XCTAssertTrue(eggs.priceSource.isUSAverage, "a per-lb price can't price eggs counted by the item")
    }

    func testInvalidPricesAreNotStored() {
        var prices = UserPrices()
        prices["Tofu"] = UserPrice(cents: 0, amount: 1, unit: .lb)
        prices["Feta"] = UserPrice(cents: 300, amount: 0, unit: .oz)
        XCTAssertTrue(prices.isEmpty)
        prices["Feta"] = UserPrice(cents: 300, amount: 8, unit: .oz)
        prices["Feta"] = nil
        XCTAssertTrue(prices.isEmpty, "clearing a price goes back to Mimi's")
    }

    func testYourPricesCanChangeTheSwap() {
        XCTAssertEqual(rankSwaps(for: meal("miso-salmon-bowl"), among: Fixtures.meals)?.id, "sesame-tofu-bowl")

        var prices = UserPrices()
        prices["Firm tofu"] = UserPrice(cents: 1200, amount: 14, unit: .oz)
        let repriced = applyingUserPrices(Fixtures.meals, prices)
        let salmon = repriced.first { $0.id == "miso-salmon-bowl" }!
        XCTAssertNotEqual(rankSwaps(for: salmon, among: repriced)?.id, "sesame-tofu-bowl", "tofu at $12 is no saving")
    }

    func testPricesRoundTripThroughJSON() throws {
        var prices = UserPrices()
        prices["Feta"] = UserPrice(cents: 449, amount: 6, unit: .oz, updated: Date(timeIntervalSince1970: 0))
        XCTAssertEqual(try JSONDecoder().decode(UserPrices.self, from: JSONEncoder().encode(prices)), prices)
    }

    func testPriceableIngredientsListEachNameOnceWithMimisPrice() {
        let items = priceableIngredients(Fixtures.meals)
        XCTAssertEqual(Set(items.map(\.id)).count, items.count)
        let chicken = items.first { $0.name == "Chicken breast" }!
        XCTAssertEqual(chicken.referenceUnit, .lb)
        XCTAssertEqual(Double(chicken.referenceCents), USAveragePrices.Series.chickenBreast.dollars * 100, accuracy: 2)
        XCTAssertEqual(items.first { $0.name == "Eggs" }?.family, .count)
        XCTAssertEqual(items.first { $0.name == "Cooked rice" }?.purchaseYield, 2.6)
    }
}
