import Foundation

/// Food groups a person can choose to skip. A preference filter only: it hides meals
/// containing these ingredients but is not an allergy filter.
public enum FoodGroup: String, CaseIterable, Codable, Hashable, Sendable {
    case fishSeafood = "fish-seafood"
    case redMeatPork = "red-meat-pork"
    case poultry
    case dairy
    case eggs

    public var label: String {
        switch self {
        case .fishSeafood: return "Fish & seafood"
        case .redMeatPork: return "Red meat & pork"
        case .poultry: return "Poultry"
        case .dairy: return "Dairy"
        case .eggs: return "Eggs"
        }
    }

    /// Lowercased ingredient names that belong to this group.
    public var ingredientNames: Set<String> {
        switch self {
        // Thai curry pastes usually contain shrimp paste.
        case .fishSeafood: return ["salmon fillet", "shrimp", "ahi tuna", "canned tuna", "green curry paste"]
        case .redMeatPork: return ["sirloin steak", "char siu bits", "ground beef", "pork chop"]
        case .poultry: return ["chicken breast", "chicken thigh", "ground turkey", "chicken broth"]
        // Pesto is made with parmesan.
        case .dairy: return [
            "shredded cheese", "sour cream", "cheddar", "feta", "parmesan", "greek yogurt",
            "butter", "heavy cream", "pesto", "tzatziki",
        ]
        case .eggs: return ["eggs", "mayo"]
        }
    }

    public func appears(in meal: Meal) -> Bool {
        meal.ingredients.contains { ingredientNames.contains($0.name.trimmingCharacters(in: .whitespaces).lowercased()) }
    }
}

public struct Preferences: Codable, Hashable, Sendable {
    public var goal: Goal
    public var skips: Set<FoodGroup>

    public init(goal: Goal = .budget, skips: Set<FoodGroup> = []) {
        self.goal = goal
        self.skips = skips
    }

    public static let standard = Preferences()

    public func allows(_ meal: Meal) -> Bool {
        !skips.contains { $0.appears(in: meal) }
    }

    public func filter(_ meals: [Meal]) -> [Meal] {
        meals.filter(allows)
    }
}
