import Foundation

/// What's left in the packs after the list's dinners, ready for another one.
public struct Leftover: Hashable, Sendable {
    public let rowId: String
    public let name: String
    public let unit: String
    public let amount: Double
    /// What the leftover cost, at the price per unit the pack was bought at.
    public let centsPerUnit: Double
    public var cents: Int { Int((amount * centsPerUnit).rounded()) }
}

/// A dinner that uses up some of what's left.
public struct LeftoverDinner: Hashable, Sendable, Identifiable {
    public let meal: Meal
    /// The leftovers it uses, the most valuable first.
    public let uses: [String]
    /// What those leftovers cost: money that would otherwise sit in the fridge.
    public let usedCents: Int
    public var id: String { meal.id }
}

/// The same key `buildList` merges rows on, so leftovers line up with any meal's ingredients.
func groceryKey(_ name: String, _ unit: String) -> String {
    "\(name.trimmingCharacters(in: .whitespaces).lowercased())|\(unit.trimmingCharacters(in: .whitespaces).lowercased())"
}

/// What whole packs leave behind. Counter items are cut to size, so they leave nothing.
public func leftovers(_ rows: [GroceryRow]) -> [Leftover] {
    rows.compactMap { row in
        guard let plan = packPlan(for: row), plan.leftover > 0, plan.pack.kind != .byWeight else { return nil }
        let bought = Double(plan.count) * plan.pack.amount
        return Leftover(
            rowId: row.id, name: row.name, unit: row.unit, amount: plan.leftover,
            centsPerUnit: Double(plan.cents) / bought
        )
    }
}

/// Dinners that use the most of what's left (by what it cost), at the same servings.
/// A dinner has to use at least `minimumCents` of leftovers to be worth suggesting, so a
/// teaspoon of the same spice never makes the cut. Cravings in `avoiding` (the one just
/// planned, or breakfast-for-dinner) still count, but rank as if they used a quarter less,
/// so a different dinner wins when it's close. Ties go to the cheaper dinner.
public func dinnersForLeftovers(
    _ rows: [GroceryRow], among meals: [Meal], servings: Int,
    excluding: Set<String> = [], avoiding: Set<Craving> = [], limit: Int = 2, minimumCents: Int = 100
) -> [LeftoverDinner] {
    let left = leftovers(rows)
    guard !left.isEmpty else { return [] }
    func rank(_ dinner: LeftoverDinner) -> Double {
        Double(dinner.usedCents) * (avoiding.contains(dinner.meal.craving) ? 0.75 : 1)
    }
    let byKey = Dictionary(left.map { (groceryKey($0.name, $0.unit), $0) }, uniquingKeysWith: { a, _ in a })

    return meals
        .filter { !excluding.contains($0.id) }
        .compactMap { meal -> LeftoverDinner? in
            // Several of a meal's ingredients can draw on one leftover, so track what each has left.
            var remaining = byKey.mapValues(\.amount)
            var valueByName: [String: Double] = [:]
            for item in scaleMeal(meal, servings: servings).ingredients {
                let key = groceryKey(item.ingredient.name, item.ingredient.unit)
                guard let leftover = byKey[key], let amount = remaining[key], amount > 0 else { continue }
                let used = min(amount, item.quantity)
                remaining[key] = amount - used
                valueByName[leftover.name, default: 0] += used * leftover.centsPerUnit
            }
            let usedCents = Int(valueByName.values.reduce(0, +).rounded())
            guard usedCents >= minimumCents else { return nil }
            let uses = valueByName.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.map(\.key)
            return LeftoverDinner(meal: meal, uses: uses, usedCents: usedCents)
        }
        .sorted {
            let a = rank($0), b = rank($1)
            return a != b ? a > b : $0.meal.priceCentsPerServing < $1.meal.priceCentsPerServing
        }
        .prefix(limit)
        .map { $0 }
}

/// "tofu", "tofu and rice", "tofu, rice and edamame": names as they read in a sentence.
public func leftoverPhrase(_ names: [String]) -> String {
    let words = names.map { $0.lowercased() }
    switch words.count {
    case 0: return ""
    case 1: return words[0]
    default: return words.dropLast().joined(separator: ", ") + " and " + words.last!
    }
}
