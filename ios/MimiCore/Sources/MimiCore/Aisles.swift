import Foundation

/// Store aisles in walking order; `other` collects anything unmapped.
public enum Aisle: String, CaseIterable, Hashable, Sendable {
    case produce = "Produce"
    case meatFish = "Meat & fish"
    case dairyEggs = "Dairy & eggs"
    case grains = "Grains & pasta"
    case pantry = "Pantry"
    case frozen = "Frozen"
    case other = "Other"
}

private let aisleByName: [String: Aisle] = [
    "salmon fillet": .meatFish, "chicken breast": .meatFish, "ground turkey": .meatFish,
    "sirloin steak": .meatFish, "shrimp": .meatFish, "char siu bits": .meatFish, "chicken thigh": .meatFish,
    "firm tofu": .dairyEggs, "shredded cheese": .dairyEggs, "sour cream": .dairyEggs,
    "cheddar": .dairyEggs, "feta": .dairyEggs, "eggs": .dairyEggs,
    "cooked rice": .grains, "rice noodles": .grains, "flour tortilla": .grains, "pita": .grains, "quinoa": .grains,
    "avocado": .produce, "broccoli": .produce, "shredded carrot": .produce, "carrot": .produce,
    "edamame": .produce, "bell pepper": .produce, "onion": .produce, "lime wedge": .produce,
    "cucumber": .produce, "tomato": .produce, "roasted peppers": .produce, "garlic": .produce,
    "scallion": .produce, "peas and carrots": .produce, "roasted vegetable mix": .produce,
    "miso glaze": .pantry, "sesame sauce": .pantry, "salsa": .pantry, "black beans": .pantry,
    "kidney beans": .pantry, "white beans": .pantry, "chickpeas": .pantry, "red lentils": .pantry,
    "diced tomato": .pantry, "coconut milk": .pantry, "chili spice blend": .pantry,
    "warm spice blend": .pantry, "olives": .pantry, "lemon dressing": .pantry, "chimichurri": .pantry,
    "ginger-soy sauce": .pantry, "soy sauce": .pantry, "sesame oil": .pantry,
    "tahini dressing": .pantry, "pumpkin seeds": .pantry,
    "teriyaki sauce": .pantry, "sesame seeds": .pantry, "pinto beans": .pantry,
    "ahi tuna": .meatFish, "ground beef": .meatFish, "pork chop": .meatFish,
    "parmesan": .dairyEggs, "greek yogurt": .dairyEggs, "butter": .dairyEggs, "heavy cream": .dairyEggs,
    "dried pasta": .grains, "corn tortilla": .grains, "burger bun": .grains, "bread slice": .grains,
    "breadcrumbs": .grains,
    "potatoes": .produce, "romaine": .produce, "cabbage": .produce, "zucchini": .produce,
    "green beans": .produce, "lemon wedge": .produce,
    "frozen spinach": .frozen, "frozen peas": .frozen,
    "canned tuna": .pantry, "green lentils": .pantry, "crushed tomatoes": .pantry, "marinara": .pantry,
    "chicken broth": .pantry, "vegetable broth": .pantry, "chipotle in adobo": .pantry,
    "curry powder": .pantry, "green curry paste": .pantry, "olive oil": .pantry, "pesto": .pantry,
    "mayo": .pantry, "ketchup": .pantry, "mustard": .pantry,
    "peanuts": .pantry, "enchilada sauce": .pantry, "mushrooms": .produce, "tzatziki": .dairyEggs,
]

/// The store aisle an ingredient is usually found in.
public func aisleFor(_ ingredientName: String) -> Aisle {
    aisleByName[ingredientName.trimmingCharacters(in: .whitespaces).lowercased()] ?? .other
}

public struct AisleGroup: Identifiable, Hashable, Sendable {
    public let aisle: Aisle
    public let rows: [GroceryRow]
    public var id: Aisle { aisle }
}

/// Groups rows by aisle in walking order, dropping empty aisles.
public func groupByAisle(_ rows: [GroceryRow]) -> [AisleGroup] {
    Aisle.allCases
        .map { aisle in AisleGroup(aisle: aisle, rows: rows.filter { $0.aisle == aisle }) }
        .filter { !$0.rows.isEmpty }
}

/// Plain-text grocery list for sharing, grouped by aisle, keeping the price disclosure.
public func listShareText(meal: Meal, servings: Int, list: GroceryList) -> String {
    var lines = ["\(meal.name) · \(servings) serving\(servings == 1 ? "" : "s")", ""]
    for group in groupByAisle(list.rows) {
        lines.append(group.aisle.rawValue)
        for row in group.rows {
            let buy = packPlan(for: row).map { " · buy \($0.text(needed: row.quantity))" } ?? ""
            lines.append("☐ \(row.name), \(Format.quantity(row.quantity, unit: row.unit)) · \(Format.money(row.priceCents))\(buy)")
        }
        lines.append("")
    }
    lines.append("Estimated total: \(Format.money(list.totalCents))")
    let total = checkout(list.rows)
    if total.leftoverCents > 0 {
        lines.append("At the register, about \(Format.approxMoney(total.registerCents)) in whole packs.")
    }
    lines.append("\(meal.priceSource). Check labels for allergens.")
    return lines.joined(separator: "\n")
}
