import Foundation

/// Something the person did that says what they like. Kept on the device only.
public enum TasteSignal: Sendable {
    case saved, unsaved, swapped, cooked, opened, lingered, skipped, keptOriginal

    /// How much it counts for this dish, and for its whole craving.
    var weights: (meal: Double, craving: Double) {
        switch self {
        case .saved: return (2, 1)
        case .unsaved: return (-2, -0.5)
        case .swapped: return (3, 2)
        case .cooked: return (3, 1.5)
        case .opened: return (0.5, 0.3)
        case .lingered: return (0.3, 0.2)
        case .skipped: return (-0.6, -0.3)
        case .keptOriginal: return (-1.5, 0)
        }
    }
}

/// What the person seems to like, learned from saves, swaps, cooks, and what they swipe past.
/// "For you" uses it to order the feed. It only ever reorders: every swap still shows, and the
/// numbers on each one never change.
public struct TasteProfile: Codable, Hashable, Sendable {
    public private(set) var cravings: [String: Double]
    public private(set) var meals: [String: Double]

    public init() {
        cravings = [:]
        meals = [:]
    }

    public var isEmpty: Bool { cravings.isEmpty && meals.isEmpty }

    public mutating func record(_ signal: TasteSignal, for meal: Meal) {
        let w = signal.weights
        meals[meal.id] = clamp((meals[meal.id] ?? 0) + w.meal, -6, 12)
        if w.craving != 0 {
            cravings[meal.craving.rawValue] = clamp((cravings[meal.craving.rawValue] ?? 0) + w.craving, -5, 10)
        }
    }

    /// How much this swap suits the person: its craving plus the dish itself.
    public func score(_ meal: Meal) -> Double {
        (cravings[meal.craving.rawValue] ?? 0) + (meals[meal.id] ?? 0)
    }

    private func clamp(_ value: Double, _ low: Double, _ high: Double) -> Double { min(max(value, low), high) }
}

/// "For you": the feed reordered by taste. Today's pick stays first (it's what the widget
/// shows); the rest are sorted by score, with the daily rotation as a gentle tie-break so the
/// order still changes from day to day. With no signals yet, nothing moves.
public func personalized(_ ordered: [Meal], by profile: TasteProfile) -> [Meal] {
    guard ordered.count > 2, !profile.isEmpty else { return ordered }
    let rest = ordered.dropFirst().enumerated().map { (offset, meal) in
        (meal, profile.score(meal) - Double(offset) * 0.15)
    }
    return [ordered[0]] + rest.sorted { $0.1 > $1.1 }.map(\.0)
}
