import Foundation

/// How far along the shop is: what's left on today's list, in the order you walk the store.
/// The list, the Lock Screen and the Dynamic Island all read it from here.
public struct ShoppingProgress: Hashable, Sendable {
    /// Rows to buy (what's at home is already off the list).
    public let total: Int
    /// Rows not yet ticked off.
    public let left: Int
    /// The next thing to pick up: the first row not ticked off, in aisle order.
    public let next: GroceryRow?

    public var bought: Int { total - left }
    /// Everything's in the basket.
    public var isDone: Bool { total > 0 && left == 0 }
    /// The person is in the store: something's ticked off and something's left.
    public var isUnderway: Bool { bought > 0 && left > 0 }
}

public func shoppingProgress(toBuy: [GroceryRow], checked: Set<String>) -> ShoppingProgress {
    let ordered = groupByAisle(toBuy).flatMap(\.rows)
    let remaining = ordered.filter { !checked.contains($0.id) }
    return ShoppingProgress(total: ordered.count, left: remaining.count, next: remaining.first)
}

extension GroceryRow {
    /// What to pick up: "1 block (14 oz)", or the recipe amount when Mimi doesn't know the pack.
    public var buyText: String {
        packPlan(for: self)?.text(needed: quantity) ?? Format.quantity(quantity, unit: unit)
    }
}
