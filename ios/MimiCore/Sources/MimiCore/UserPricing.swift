import Foundation

/// How an ingredient is measured, so a shelf price can be converted to a serving.
public enum UnitFamily: String, Codable, Hashable, Sendable {
    case weight, volume, count

    /// The family of a recipe unit, and how many base units (g, ml or items) one of it is.
    public static func of(recipeUnit: String) -> (family: UnitFamily, base: Double) {
        switch recipeUnit.trimmingCharacters(in: .whitespaces).lowercased() {
        case "g": return (.weight, 1)
        case "kg": return (.weight, 1000)
        case "ml": return (.volume, 1)
        case "tbsp": return (.volume, 14.787)
        case "tsp": return (.volume, 4.929)
        default: return (.count, 1) // "", "cloves" and other countable units
        }
    }

    /// Units a person can price this in, most common first.
    public var packageUnits: [PackageUnit] {
        switch self {
        case .weight: return [.lb, .oz, .kg, .g]
        case .volume: return [.flOz, .ml, .liter, .tbsp, .tsp]
        case .count: return [.item, .dozen]
        }
    }
}

/// The unit on a shelf tag: "$3.49 for 1 lb".
public enum PackageUnit: String, Codable, CaseIterable, Hashable, Sendable {
    case g, kg, oz, lb, ml, liter, flOz, tbsp, tsp, item, dozen

    public var family: UnitFamily {
        switch self {
        case .g, .kg, .oz, .lb: return .weight
        case .ml, .liter, .flOz, .tbsp, .tsp: return .volume
        case .item, .dozen: return .count
        }
    }

    /// Size in base units (g, ml or items).
    public var base: Double {
        switch self {
        case .g: return 1
        case .kg: return 1000
        case .oz: return 28.3495
        case .lb: return 453.592
        case .ml: return 1
        case .liter: return 1000
        case .flOz: return 29.5735
        case .tbsp: return 14.787
        case .tsp: return 4.929
        case .item: return 1
        case .dozen: return 12
        }
    }

    public var label: String {
        switch self {
        case .flOz: return "fl oz"
        case .liter: return "L"
        case .item: return "item"
        default: return rawValue
        }
    }
}

/// What a person pays: `cents` for `amount` of `unit`, as bought (dry rice, dry beans).
public struct UserPrice: Codable, Hashable, Sendable {
    public var cents: Int
    public var amount: Double
    public var unit: PackageUnit
    public var updated: Date

    public init(cents: Int, amount: Double, unit: PackageUnit, updated: Date = .now) {
        self.cents = cents
        self.amount = amount
        self.unit = unit
        self.updated = updated
    }

    public var isValid: Bool { cents > 0 && cents <= 100_000 && amount > 0 }

    /// Cost of one serving of `ingredient`, or nil if this price can't measure it
    /// (a per-lb price for something counted in items).
    public func centsPerServing(of ingredient: Ingredient) -> Int? {
        let recipe = UnitFamily.of(recipeUnit: ingredient.unit)
        guard isValid, recipe.family == unit.family else { return nil }
        let boughtAmount = ingredient.quantityPerServing * recipe.base / ingredient.purchaseYield
        return max(1, Int((Double(cents) * boughtAmount / (amount * unit.base)).rounded()))
    }
}

/// A person's own prices, keyed by ingredient name so one price covers every meal using it.
public struct UserPrices: Codable, Hashable, Sendable {
    public private(set) var byName: [String: UserPrice] = [:]

    public init(_ byName: [String: UserPrice] = [:]) {
        self.byName = byName
    }

    public static func key(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespaces).lowercased()
    }

    public subscript(name: String) -> UserPrice? {
        get { byName[Self.key(name)] }
        set { byName[Self.key(name)] = newValue?.isValid == true ? newValue : nil }
    }

    public var isEmpty: Bool { byName.isEmpty }
}

extension Ingredient {
    public func priced(with prices: UserPrices) -> Ingredient {
        guard let price = prices[name], let cents = price.centsPerServing(of: self) else { return self }
        return Ingredient(
            id: id, name: name, quantityPerServing: quantityPerServing, unit: unit,
            priceCentsPerServing: cents, priceSource: .yours, purchaseYield: purchaseYield
        )
    }
}

extension Meal {
    /// The same meal with the person's prices in place; total and label follow.
    public func priced(with prices: UserPrices) -> Meal {
        guard !prices.isEmpty else { return self }
        return Meal(
            id: id, name: name, description: description, photo: photo, tags: tags,
            timeMinutes: timeMinutes, proteinG: proteinG, kcal: kcal,
            ingredients: ingredients.map { $0.priced(with: prices) },
            note: note, craving: craving
        )
    }
}

public func applyingUserPrices(_ meals: [Meal], _ prices: UserPrices) -> [Meal] {
    prices.isEmpty ? meals : meals.map { $0.priced(with: prices) }
}

/// One row on the "Your prices" screen: an ingredient as it appears across all meals.
public struct PriceableIngredient: Identifiable, Hashable, Sendable {
    public var id: String { UserPrices.key(name) }
    public let name: String
    public let family: UnitFamily
    /// Bought dry, then weighs this many times more cooked (1 if eaten as bought).
    public let purchaseYield: Double
    /// Mimi's own price in cents per one `referenceUnit`, before any edit.
    public let referenceCents: Int
    public let referenceUnit: PackageUnit
    public let referenceSource: PriceSource
}

/// Every distinct ingredient, alphabetically, with Mimi's own price as a reference.
public func priceableIngredients(_ meals: [Meal]) -> [PriceableIngredient] {
    var seen: [String: PriceableIngredient] = [:]
    for item in meals.flatMap(\.ingredients) where seen[UserPrices.key(item.name)] == nil {
        let recipe = UnitFamily.of(recipeUnit: item.unit)
        let unit = recipe.family.packageUnits[0]
        let boughtBase = item.quantityPerServing * recipe.base / item.purchaseYield
        guard boughtBase > 0 else { continue }
        let cents = Int((Double(item.priceCentsPerServing) * unit.base / boughtBase).rounded())
        seen[UserPrices.key(item.name)] = PriceableIngredient(
            name: item.name, family: recipe.family, purchaseYield: item.purchaseYield,
            referenceCents: cents, referenceUnit: unit, referenceSource: item.priceSource
        )
    }
    return seen.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
}
