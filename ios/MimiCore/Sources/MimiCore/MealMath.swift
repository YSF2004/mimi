import Foundation

/// Rounds half away from zero, matching how the percentages read to a person.
func roundedInt(_ value: Double) -> Int {
    Int(value.rounded(.toNearestOrAwayFromZero))
}

/// Compares a candidate swap against an original meal, per serving.
public func compareMeals(_ original: Meal, _ swap: Meal) -> MealComparison {
    let savingsCents = original.priceCentsPerServing - swap.priceCentsPerServing
    return MealComparison(
        proteinRetainedPct: roundedInt(swap.proteinG / original.proteinG * 100),
        priceSavingsPct: roundedInt(Double(savingsCents) / Double(original.priceCentsPerServing) * 100),
        priceSavingsCents: savingsCents,
        extraMinutes: swap.timeMinutes - original.timeMinutes
    )
}

/// Scales nutrition, price and ingredient quantities to a number of servings (minimum 1).
public func scaleMeal(_ meal: Meal, servings: Int) -> ScaledMeal {
    let n = max(1, servings)
    return ScaledMeal(
        meal: meal,
        servings: n,
        proteinG: meal.proteinG * Double(n),
        kcal: meal.kcal * n,
        priceCents: meal.priceCentsPerServing * n,
        ingredients: meal.ingredients.map {
            ScaledIngredient(ingredient: $0, quantity: $0.quantityPerServing * Double(n), priceCents: $0.priceCentsPerServing * n)
        }
    )
}

/// Builds one grocery list for several meals at a serving count. Ingredients
/// with the same name and unit merge into one row; the total is the sum of the rows.
public func buildList(_ meals: [Meal], servings: Int) -> GroceryList {
    var order: [String] = []
    var rows: [String: GroceryRow] = [:]

    for meal in meals {
        for item in scaleMeal(meal, servings: servings).ingredients {
            let name = item.ingredient.name
            let unit = item.ingredient.unit
            let key = "\(name.trimmingCharacters(in: .whitespaces).lowercased())|\(unit.trimmingCharacters(in: .whitespaces).lowercased())"
            if let existing = rows[key] {
                rows[key] = GroceryRow(
                    id: key, name: existing.name, unit: existing.unit,
                    quantity: existing.quantity + item.quantity,
                    priceCents: existing.priceCents + item.priceCents,
                    aisle: existing.aisle,
                    // A row only counts as measured if every part of it is.
                    priceSource: existing.priceSource == item.ingredient.priceSource ? existing.priceSource : .sample
                )
            } else {
                order.append(key)
                rows[key] = GroceryRow(
                    id: key, name: name, unit: unit, quantity: item.quantity,
                    priceCents: item.priceCents, aisle: aisleFor(name),
                    priceSource: item.ingredient.priceSource
                )
            }
        }
    }

    let ordered = order.compactMap { rows[$0] }
    return GroceryList(rows: ordered, totalCents: ordered.reduce(0) { $0 + $1.priceCents })
}

public let minimumProteinRetainedPct = 70

/// The best swap for a meal. Every candidate must share the meal's craving, keep at least
/// 70% of the protein and cost less; the goal only decides which qualifying swap wins:
/// budget = biggest saving, protein = most protein kept, speed = fewest minutes.
/// When two swaps are close on the goal (within 25¢, 5% of protein or 5 minutes), the one that
/// uses more of the person's pantry wins. Then the exact goal value, the biggest saving and the
/// most protein decide. With an empty pantry this is simply the goal order. Nil if none qualifies.
public func rankSwaps(for meal: Meal, among candidates: [Meal], goal: Goal = .budget, pantry: Pantry = Pantry()) -> Meal? {
    func primary(_ swap: Meal, _ c: MealComparison) -> Int {
        switch goal {
        case .budget: return c.priceSavingsCents
        case .protein: return c.proteinRetainedPct
        case .speed: return -swap.timeMinutes
        }
    }
    /// "Close enough to call it a tie" bands for each goal.
    func band(_ value: Int) -> Int {
        let width: Double = goal == .budget ? 25 : 5
        return Int((Double(value) / width).rounded(.down))
    }

    return candidates
        .filter { $0.id != meal.id && $0.craving == meal.craving }
        .map { (meal: $0, comparison: compareMeals(meal, $0), home: pantryCoverage($0, pantry).have) }
        .filter { $0.comparison.proteinRetainedPct >= minimumProteinRetainedPct && $0.comparison.priceSavingsCents > 0 }
        .sorted { a, b in
            let pa = primary(a.meal, a.comparison), pb = primary(b.meal, b.comparison)
            if band(pa) != band(pb) { return band(pa) > band(pb) }
            if a.home != b.home { return a.home > b.home }
            if pa != pb { return pa > pb }
            if a.comparison.priceSavingsCents != b.comparison.priceSavingsCents {
                return a.comparison.priceSavingsCents > b.comparison.priceSavingsCents
            }
            return a.comparison.proteinRetainedPct > b.comparison.proteinRetainedPct
        }
        .first?.meal
}
