import Foundation

public struct SwapPair: Hashable, Sendable {
    public let original: Meal
    public let swap: Meal
}

/// Every meal that has a qualifying swap for the goal, paired with it; the featured meal first.
public func swapPairs(_ meals: [Meal], goal: Goal = .protein, featuredId: String? = Fixtures.featuredMealId) -> [SwapPair] {
    let pairs = meals.compactMap { original in
        rankSwaps(for: original, among: meals, goal: goal).map { SwapPair(original: original, swap: $0) }
    }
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
        case .protein: suffix = " kept"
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
        finePrint: [original.priceSource, "Check labels for allergens."],
        shareText: "Swapped \(original.name.lowercased()) for \(swap.name.lowercased()): "
            + "kept \(c.proteinRetainedPct)% of the protein and saved \(savings) (\(c.priceSavingsPct)% less). "
            + "\(original.priceSource)."
    )
}

/// The big line at the top of Tonight: the saving, then what else the swap gives,
/// phrased for the goal. Every figure comes from the two meals.
public struct SwapHeadline: Hashable, Sendable {
    /// e.g. "$1.45"
    public let savings: String
    /// e.g. "and keep 94% of the protein."
    public let detail: String
}

public func swapHeadline(original: Meal, swap: Meal, goal: Goal) -> SwapHeadline {
    let c = compareMeals(original, swap)
    let detail: String
    if goal == .speed, c.extraMinutes < 0 {
        detail = "and it’s ready \(-c.extraMinutes) min sooner."
    } else {
        detail = "and keep \(c.proteinRetainedPct)% of the protein."
    }
    return SwapHeadline(savings: Format.money(c.priceSavingsCents), detail: detail)
}
