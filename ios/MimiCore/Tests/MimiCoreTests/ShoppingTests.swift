import XCTest
@testable import MimiCore

final class ShoppingTests: XCTestCase {
    private func row(_ name: String, _ aisle: Aisle) -> GroceryRow {
        GroceryRow(id: name, name: name, unit: "g", quantity: 100, priceCents: 100, aisle: aisle, priceSource: .sample)
    }

    func testNextFollowsTheWalkThroughTheStore() {
        // Listed pantry first, but produce comes first in the store.
        let rows = [row("salsa", .pantry), row("avocado", .produce), row("eggs", .dairyEggs)]
        let start = shoppingProgress(toBuy: rows, checked: [])
        XCTAssertEqual(start.next?.name, "avocado")
        XCTAssertEqual(start.left, 3)
        XCTAssertFalse(start.isUnderway, "Nothing ticked off yet: not in the store")

        let middle = shoppingProgress(toBuy: rows, checked: ["avocado"])
        XCTAssertEqual(middle.next?.name, "eggs")
        XCTAssertEqual(middle.bought, 1)
        XCTAssertTrue(middle.isUnderway)
    }

    func testDoneOnlyWhenEverythingIsBought() {
        let rows = [row("salsa", .pantry), row("avocado", .produce)]
        let done = shoppingProgress(toBuy: rows, checked: ["salsa", "avocado"])
        XCTAssertTrue(done.isDone)
        XCTAssertFalse(done.isUnderway)
        XCTAssertNil(done.next)
        XCTAssertFalse(shoppingProgress(toBuy: [], checked: []).isDone, "An empty list isn't a finished shop")
    }

    func testEveryFixtureMealHasSomethingToPickUpFirst() {
        for meal in Fixtures.meals {
            let progress = shoppingProgress(toBuy: buildList([meal], servings: 2).rows, checked: [])
            XCTAssertNotNil(progress.next, meal.id)
            XCTAssertFalse(progress.next?.buyText.isEmpty ?? true, meal.id)
        }
    }
}
