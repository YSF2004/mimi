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
                    aisle: existing.aisle
                )
            } else {
                order.append(key)
                rows[key] = GroceryRow(
                    id: key, name: name, unit: unit, quantity: item.quantity,
                    priceCents: item.priceCents, aisle: aisleFor(name)
                )
            }
        }
    }

    let ordered = order.compactMap { rows[$0] }
    return GroceryList(rows: ordered, totalCents: ordered.reduce(0) { $0 + $1.priceCents })
}

public let minimumProteinRetainedPct = 70

/// The best swap for a meal. Every goal only considers swaps that keep at least
/// 70% of the protein and cost less; the goal decides which of those wins:
/// - `.protein`: most protein kept, then biggest saving, then fastest.
/// - `.budget`: biggest saving, then most protein kept, then fastest.
/// - `.speed`: fastest to make, then biggest saving, then most protein kept.
/// Ties after that keep the candidates' order. Nil if nothing qualifies.
public func rankSwaps(for meal: Meal, among candidates: [Meal], goal: Goal = .protein) -> Meal? {
    let qualifying = candidates
        .filter { $0.id != meal.id }
        .map { (meal: $0, comparison: compareMeals(meal, $0)) }
        .filter { $0.comparison.proteinRetainedPct >= minimumProteinRetainedPct && $0.comparison.priceSavingsCents > 0 }

    // Each key is "higher is better"; the first key that differs decides.
    func keys(_ c: MealComparison) -> [Int] {
        switch goal {
        case .protein: return [c.proteinRetainedPct, c.priceSavingsCents, -c.extraMinutes]
        case .budget: return [c.priceSavingsCents, c.proteinRetainedPct, -c.extraMinutes]
        case .speed: return [-c.extraMinutes, c.priceSavingsCents, c.proteinRetainedPct]
        }
    }

    // `max(by:)` keeps the earlier element on a full tie.
    return qualifying.max { keys($0.comparison).lexicographicallyPrecedes(keys($1.comparison)) }?.meal
}

public extension Goal {
    /// One line under the goal picker: how this goal picks, including the shared rule.
    var swapRule: String {
        let pick: String
        switch self {
        case .protein: pick = "Most protein kept"
        case .budget: pick = "Biggest saving"
        case .speed: pick = "Fastest to make"
        }
        return "\(pick), among cheaper meals that keep \(minimumProteinRetainedPct)%+ of the protein."
    }

    /// The full "Why this swap?" answer for the Compare screen.
    var swapExplanation: String {
        let pick: String
        switch self {
        case .protein: pick = "the one that keeps the most protein"
        case .budget: pick = "the one that saves the most"
        case .speed: pick = "the fastest one to make"
        }
        return "Mimi only suggests a meal that costs less and keeps at least \(minimumProteinRetainedPct)% of the protein. "
            + "Your goal is \(label.lowercased()), so of those it picks \(pick)."
    }
}
