import Foundation

/// What decides between swaps that already keep 70%+ of the protein and cost less.
public enum Goal: String, CaseIterable, Codable, Sendable {
    case budget, protein, speed

    public var label: String {
        switch self {
        case .budget: return "Save the most"
        case .protein: return "Keep the most protein"
        case .speed: return "Fastest to make"
        }
    }

    public var detail: String {
        switch self {
        case .budget: return "The biggest saving that still keeps at least 70% of the protein."
        case .protein: return "The cheaper swap that keeps the most protein."
        case .speed: return "The cheaper swap that’s quickest to cook."
        }
    }
}

public enum MealTag: String, CaseIterable, Sendable {
    case highProtein = "high-protein"
    case quick
    case under8 = "under-8"

    public var label: String {
        switch self {
        case .highProtein: return "High protein"
        case .quick: return "Quick"
        case .under8: return "Under $8"
        }
    }
}

/// What someone is in the mood for. A swap must stay in the same family,
/// so "same craving, smarter version" holds: a rice bowl for a rice bowl, chili for chili.
public enum Craving: String, CaseIterable, Sendable {
    case japaneseBowl, texMex, chiliStew, greekSalad, wok, steakNight, grainBowl
    case pasta, curry, burger, breakfast, soup, other

    /// Short name for headers and menu cards: "Pasta night".
    public var label: String {
        switch self {
        case .japaneseBowl: return "Japanese bowls"
        case .texMex: return "Tex-Mex"
        case .chiliStew: return "Chili & stew"
        case .greekSalad: return "Greek salads"
        case .wok: return "Stir fry"
        case .steakNight: return "Steak night"
        case .grainBowl: return "Grain bowls"
        case .pasta: return "Pasta night"
        case .curry: return "Curry"
        case .burger: return "Burgers"
        case .breakfast: return "Breakfast for dinner"
        case .soup: return "Soup"
        case .other: return "More dinners"
        }
    }

    /// Reads inside a sentence: "Craving a Japanese-style bowl?"
    public var phrase: String {
        switch self {
        case .japaneseBowl: return "a Japanese-style bowl"
        case .texMex: return "Tex-Mex"
        case .chiliStew: return "chili or stew"
        case .greekSalad: return "a Greek salad"
        case .wok: return "a stir fry"
        case .steakNight: return "steak night"
        case .grainBowl: return "a grain bowl"
        case .pasta: return "pasta night"
        case .curry: return "a curry"
        case .burger: return "a burger"
        case .breakfast: return "breakfast for dinner"
        case .soup: return "a bowl of soup"
        case .other: return "something good"
        }
    }
}

/// A meal's picture: a bundled photo, or a two-color gradient tile for meals
/// that have no real photography (never a stand-in photo of a different dish).
public enum MealPhoto: Hashable, Sendable {
    case asset(String)
    case gradient(fromHex: UInt32, toHex: UInt32)
}

public struct Ingredient: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    /// Quantity for one serving of the meal.
    public let quantityPerServing: Double
    public let unit: String
    /// Price contribution for one serving, in US cents.
    public let priceCentsPerServing: Int
    public let priceSource: PriceSource
    /// Cooked weight per weight bought: rice is bought dry and weighs about 2.6x cooked. 1 if eaten as bought.
    public let purchaseYield: Double

    public init(
        id: String, name: String, quantityPerServing: Double, unit: String,
        priceCentsPerServing: Int, priceSource: PriceSource = .sample, purchaseYield: Double = 1
    ) {
        self.id = id
        self.name = name
        self.quantityPerServing = quantityPerServing
        self.unit = unit
        self.priceCentsPerServing = priceCentsPerServing
        self.priceSource = priceSource
        self.purchaseYield = purchaseYield
    }
}

public struct Meal: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let description: String
    public let photo: MealPhoto
    public let tags: Set<MealTag>
    public let timeMinutes: Int
    public let proteinG: Double
    public let kcal: Int
    /// Price for one serving, in US cents.
    public let priceCentsPerServing: Int
    public let ingredients: [Ingredient]
    /// Short note shown under the comparison, e.g. "Best when recovery is the priority."
    public let note: String
    /// Which prices this meal's total is built from, e.g. "US avg (BLS, Oct 2026) + sample prices".
    public let priceSource: String
    public let craving: Craving

    public init(
        id: String, name: String, description: String, photo: MealPhoto, tags: Set<MealTag>,
        timeMinutes: Int, proteinG: Double, kcal: Int, priceCentsPerServing: Int? = nil,
        ingredients: [Ingredient], note: String, priceSource: String? = nil, craving: Craving = .other
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.photo = photo
        self.tags = tags
        self.timeMinutes = timeMinutes
        self.proteinG = proteinG
        self.kcal = kcal
        self.priceCentsPerServing = priceCentsPerServing ?? ingredients.reduce(0) { $0 + $1.priceCentsPerServing }
        self.ingredients = ingredients
        self.note = note
        self.priceSource = priceSource ?? priceSourceLabel(ingredients)
        self.craving = craving
    }
}

public struct ScaledIngredient: Identifiable, Hashable, Sendable {
    public let ingredient: Ingredient
    public let quantity: Double
    public let priceCents: Int
    public var id: String { ingredient.id }
}

public struct ScaledMeal: Hashable, Sendable {
    public let meal: Meal
    public let servings: Int
    public let proteinG: Double
    public let kcal: Int
    public let priceCents: Int
    public let ingredients: [ScaledIngredient]
}

public struct GroceryRow: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let unit: String
    public let quantity: Double
    public let priceCents: Int
    public let aisle: Aisle
    public let priceSource: PriceSource
}

public struct GroceryList: Hashable, Sendable {
    public let rows: [GroceryRow]
    public let totalCents: Int

    public init(rows: [GroceryRow], totalCents: Int) {
        self.rows = rows
        self.totalCents = totalCents
    }
}

public struct MealComparison: Hashable, Sendable {
    public let proteinRetainedPct: Int
    public let priceSavingsPct: Int
    public let priceSavingsCents: Int
    public let extraMinutes: Int
}
