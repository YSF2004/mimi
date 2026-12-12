import XCTest
@testable import MimiCore

final class GroceryExtrasTests: XCTestCase {
    private var tofuBowl: Meal { Fixtures.meals.first { $0.id == "sesame-tofu-bowl" }! }

    func testEverySeededIngredientHasAKnownAisle() {
        let unknown = Fixtures.meals.flatMap(\.ingredients).filter { aisleFor($0.name) == .other }
        XCTAssertEqual(unknown.map(\.name), [])
    }

    func testGroupsInStoreOrderAndKeepsEveryRow() {
        let list = buildList([tofuBowl], servings: 1)
        let groups = groupByAisle(list.rows)
        XCTAssertEqual(groups.map(\.aisle), [.produce, .dairyEggs, .grains, .pantry])
        XCTAssertEqual(groups.flatMap(\.rows).count, list.rows.count)
    }

    func testShareTextListsEveryRowAndTheTotal() {
        let list = buildList([tofuBowl], servings: 2)
        let text = listShareText(meal: tofuBowl, servings: 2, list: list)
        XCTAssertTrue(text.contains("Sesame tofu bowl · 2 servings"))
        XCTAssertTrue(text.contains("Firm tofu, 1 block (14 oz) · $2.40"))
        XCTAssertTrue(text.contains("Estimated at the register: \(Format.approxMoney(checkout(list.rows).registerCents))"))
        XCTAssertTrue(text.contains("US avg (BLS, \(USAveragePrices.periodLabel)) + store prices (Open Prices, \(StorePrices.periodLabel)) + sample prices (\(samplePriceMonth))"))
        XCTAssertEqual(text.split(separator: "\n").filter { $0.hasPrefix("☐ ") }.count, list.rows.count)
    }
}
