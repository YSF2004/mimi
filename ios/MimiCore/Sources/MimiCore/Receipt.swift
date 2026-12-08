import Foundation

public struct SwapPair: Hashable, Sendable {
    public let original: Meal
    public let swap: Meal
}

/// What every meal Mimi picks keeps, so its price means something on its own. Enforced in
/// `swapPairs`, so it stays true with the person's own prices and region.
public enum PickPromise {
    public static let maxCentsPerServing = 500
    public static let minProteinG: Double = 20
    public static let sentence = "Every pick is under $5 a serving at estimated prices, with at least 20g of protein."

    public static func holds(for meal: Meal) -> Bool {
        meal.priceCentsPerServing < maxCentsPerServing && meal.proteinG >= minProteinG
    }
}

/// Every allowed meal that has a qualifying swap, paired with it; the featured meal first.
/// Skipped food groups are removed from both sides, so a skipped food is never suggested, and
/// every pick keeps the PickPromise.
public func swapPairs(
    _ meals: [Meal],
    featuredId: String? = Fixtures.featuredMealId,
    preferences: Preferences = .standard,
    pantry: Pantry = Pantry()
) -> [SwapPair] {
    let allowed = preferences.filter(meals)
    let pairs = allowed.compactMap { original in
        rankSwaps(for: original, among: allowed, goal: preferences.goal, pantry: pantry).map { SwapPair(original: original, swap: $0) }
    }.filter { PickPromise.holds(for: $0.swap) }
    let featured = pairs.filter { $0.original.id == featuredId }
    return featured + pairs.filter { $0.original.id != featuredId }
}

public struct Receipt: Hashable, Sendable {
    public struct Item: Hashable, Sendable {
        public let label: String
        public let name: String
        public let price: String
        public let struck: Bool
    }

    public struct Row: Hashable, Sendable {
        public let label: String
        public let change: String
        public let delta: String
        public let tone: ScoreRow.Tone
    }

    public let dateLabel: String
    public let items: [Item]
    public let rows: [Row]
    public let savings: String
    public let finePrint: [String]
    public let shareText: String
}

private func withUnit(_ value: String, _ unit: String) -> String {
    switch unit {
    case "": return value
    case "g": return "\(value)g"
    default: return "\(value) \(unit)"
    }
}

/// Everything printed on a swap receipt, for the screen and the shared image alike,
/// so the two can never disagree. Every figure comes from the meal data.
public func buildReceipt(original: Meal, swap: Meal, dateLabel: String) -> Receipt {
    let c = compareMeals(original, swap)
    let savings = Format.money(c.priceSavingsCents)
    let rows = scoreboardRows(original, swap).map { row -> Receipt.Row in
        let suffix: String
        switch row.kind {
        case .protein: suffix = row.delta.hasPrefix("+") ? " more" : " kept"
        case .price: suffix = " less"
        case .time: suffix = ""
        }
        return Receipt.Row(
            label: row.label,
            change: "\(withUnit(row.originalValue, row.valueUnit)) → \(withUnit(row.swapValue, row.valueUnit))",
            delta: row.delta + suffix,
            tone: row.tone
        )
    }

    return Receipt(
        dateLabel: dateLabel,
        items: [
            .init(label: "Craving", name: original.name, price: Format.money(original.priceCentsPerServing), struck: true),
            .init(label: "Swap", name: swap.name, price: Format.money(swap.priceCentsPerServing), struck: false),
        ],
        rows: rows,
        savings: savings,
        finePrint: [priceSourceLabel(meals: [original, swap]), "Check labels for allergens."],
        shareText: "Swapped \(original.name.lowercased()) for \(swap.name.lowercased()): "
            + "kept \(c.proteinRetainedPct)% of the protein and saved \(savings) (\(c.priceSavingsPct)% less). "
            + "\(priceSourceLabel(meals: [original, swap]))."
    )
}

/// Each swap dish once. When several cravings share the same swap (black bean tacos for both
/// fajitas and carne asada), the feed keeps the pairing that saves the most, at the spot where the
/// dish first comes up. The first pair, today's pick, always stays exactly as it is.
public func uniqueSwaps(_ ordered: [SwapPair]) -> [SwapPair] {
    guard let first = ordered.first else { return [] }
    var best: [String: SwapPair] = [:]
    for pair in ordered.dropFirst() where pair.swap.id != first.swap.id {
        let saving = compareMeals(pair.original, pair.swap).priceSavingsCents
        if let current = best[pair.swap.id], compareMeals(current.original, current.swap).priceSavingsCents >= saving { continue }
        best[pair.swap.id] = pair
    }
    var seen: Set<String> = [first.swap.id]
    var result = [first]
    for pair in ordered.dropFirst() where !seen.contains(pair.swap.id) {
        seen.insert(pair.swap.id)
        if let chosen = best[pair.swap.id] { result.append(chosen) }
    }
    return result
}
