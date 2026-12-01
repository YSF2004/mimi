import Foundation

/// What the person always keeps at home (rice, oil, spices…). Those ingredients are left off
/// every list. Meal prices never change: the pantry only changes what's left to buy.
public struct Pantry: Codable, Hashable, Sendable {
    /// Ingredient keys (lowercased names) the person always has.
    public private(set) var always: Set<String>

    public init(always: Set<String> = []) {
        self.always = always
    }

    public var isEmpty: Bool { always.isEmpty }

    public func has(_ ingredientName: String) -> Bool {
        always.contains(UserPrices.key(ingredientName))
    }

    public mutating func set(_ ingredientName: String, _ isOn: Bool) {
        let key = UserPrices.key(ingredientName)
        if isOn { always.insert(key) } else { always.remove(key) }
    }

    public mutating func toggle(_ ingredientName: String) {
        set(ingredientName, !has(ingredientName))
    }

    /// Staples most kitchens keep, offered when setting up the pantry. All appear in Mimi's meals.
    public static let commonStaples: [String] = [
        "Cooked rice", "Dried pasta", "Quinoa", "Red lentils", "Eggs", "Onion", "Garlic",
        "Olive oil", "Sesame oil", "Butter", "Soy sauce", "Curry powder", "Chili spice blend",
        "Salsa", "Ketchup", "Mustard", "Mayo", "Breadcrumbs", "Sesame seeds",
    ]
}

/// How many of a meal's ingredients are in the pantry.
public func pantryCoverage(_ meal: Meal, _ pantry: Pantry) -> (have: Int, total: Int) {
    (meal.ingredients.filter { pantry.has($0.name) }.count, meal.ingredients.count)
}

/// A grocery list split into what to buy and what's already at home.
public struct SplitList: Hashable, Sendable {
    public let toBuy: [GroceryRow]
    public let atHome: [GroceryRow]
    public var toBuyCents: Int { toBuy.reduce(0) { $0 + $1.priceCents } }
    public var atHomeCents: Int { atHome.reduce(0) { $0 + $1.priceCents } }
}

/// A row is at home if the person marked it for this list (`haveRowIds`) or always keeps it.
public func splitList(_ list: GroceryList, haveRowIds: Set<String>, pantry: Pantry) -> SplitList {
    let isHome: (GroceryRow) -> Bool = { haveRowIds.contains($0.id) || pantry.has($0.name) }
    return SplitList(toBuy: list.rows.filter { !isHome($0) }, atHome: list.rows.filter(isHome))
}
