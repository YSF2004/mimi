import Foundation

public enum CompareSide: String, Hashable, Sendable {
    case original, swap
}

public enum Better: Hashable, Sendable {
    case original, swap, tie
}

public struct ScoreRow: Identifiable, Hashable, Sendable {
    public enum Kind: String, Sendable { case protein, time, price }
    public enum Tone: Sendable { case accent, ink, savings }

    public let kind: Kind
    public let label: String
    public let unit: String
    public let originalValue: String
    public let swapValue: String
    public let valueUnit: String
    public let better: Better
    /// Bar length as a fraction (0...1) of the larger of the two values.
    public let originalBar: Double
    public let swapBar: Double
    public let delta: String
    public let deltaCaption: String
    public let tone: Tone

    public var id: Kind { kind }
}

private func pickBetter(_ original: Double, _ swap: Double, higherIsBetter: Bool) -> Better {
    if original == swap { return .tie }
    return (original > swap) == higherIsBetter ? .original : .swap
}

private func bars(_ a: Double, _ b: Double) -> (Double, Double) {
    let maxValue = max(a, b)
    guard maxValue > 0 else { return (0, 0) }
    return ((a / maxValue * 1000).rounded() / 1000, (b / maxValue * 1000).rounded() / 1000)
}

/// The three rows of the Compare scoreboard, every figure derived from the two meals.
public func scoreboardRows(_ original: Meal, _ swap: Meal) -> [ScoreRow] {
    let c = compareMeals(original, swap)

    let proteinBars = bars(original.proteinG, swap.proteinG)
    let timeBars = bars(Double(original.timeMinutes), Double(swap.timeMinutes))
    let priceBars = bars(Double(original.priceCentsPerServing), Double(swap.priceCentsPerServing))

    let timeDelta: String
    let timeCaption: String
    switch c.extraMinutes {
    case 0: timeDelta = "Same"; timeCaption = "same time"
    case let m where m > 0: timeDelta = "+\(m) min"; timeCaption = "extra time"
    case let m: timeDelta = "−\(-m) min"; timeCaption = "faster"
    }

    return [
        ScoreRow(
            kind: .protein, label: "Protein", unit: "grams",
            originalValue: Format.number(original.proteinG), swapValue: Format.number(swap.proteinG), valueUnit: "g",
            better: pickBetter(original.proteinG, swap.proteinG, higherIsBetter: true),
            originalBar: proteinBars.0, swapBar: proteinBars.1,
            delta: proteinDelta(original, swap), deltaCaption: proteinGainG(original, swap) > 0 ? "more protein" : "protein kept",
            tone: .accent
        ),
        ScoreRow(
            kind: .time, label: "Time", unit: "minutes",
            originalValue: "\(original.timeMinutes)", swapValue: "\(swap.timeMinutes)", valueUnit: "min",
            better: pickBetter(Double(original.timeMinutes), Double(swap.timeMinutes), higherIsBetter: false),
            originalBar: timeBars.0, swapBar: timeBars.1,
            delta: timeDelta, deltaCaption: timeCaption, tone: .ink
        ),
        ScoreRow(
            kind: .price, label: "Price", unit: "USD",
            originalValue: Format.money(original.priceCentsPerServing), swapValue: Format.money(swap.priceCentsPerServing), valueUnit: "",
            better: pickBetter(Double(original.priceCentsPerServing), Double(swap.priceCentsPerServing), higherIsBetter: false),
            originalBar: priceBars.0, swapBar: priceBars.1,
            delta: "\(abs(c.priceSavingsPct))%", deltaCaption: c.priceSavingsPct >= 0 ? "cheaper" : "pricier", tone: .savings
        ),
    ]
}

/// Grams of protein the swap adds, rounded; 0 when it keeps the same or less.
public func proteinGainG(_ original: Meal, _ swap: Meal) -> Double {
    let gain = (swap.proteinG - original.proteinG).rounded()
    return gain > 0 ? gain : 0
}

/// "75%" of the protein kept, or "+4g" when the swap has more. "118% kept" reads oddly.
public func proteinDelta(_ original: Meal, _ swap: Meal) -> String {
    let gain = proteinGainG(original, swap)
    return gain > 0 ? "+\(Format.number(gain))g" : "\(compareMeals(original, swap).proteinRetainedPct)%"
}
