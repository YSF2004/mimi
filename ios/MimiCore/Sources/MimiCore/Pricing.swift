import Foundation

/// One published U.S. average retail price (BLS Average Price Data).
public struct USAveragePrice: Hashable, Sendable {
    public let seriesId: String
    public let title: String
    /// "YYYY-MM" the price is for.
    public let period: String
    public let dollars: Double
    /// The price is per this many grams, or per this many items.
    public let perGrams: Double?
    public let perCount: Double?

    public init(seriesId: String, title: String, period: String, dollars: Double, perGrams: Double? = nil, perCount: Double? = nil) {
        self.seriesId = seriesId
        self.title = title
        self.period = period
        self.dollars = dollars
        self.perGrams = perGrams
        self.perCount = perCount
    }

    /// Cost in cents of `amount` grams (or items, for a per-count price).
    public func cents(for amount: Double) -> Int {
        let units = perGrams ?? perCount ?? 1
        return Int((dollars * 100 * amount / units).rounded())
    }
}

/// The median of real US shelf prices people logged in Open Prices (Open Food Facts).
public struct StorePrice: Hashable, Sendable {
    public let centsPerGram: Double?
    public let centsPerItem: Double?
    /// For tablespoon-measured ingredients (butter, oil): grams in one tablespoon.
    public let gramsPerTbsp: Double?
    /// How many real prices, from how many stores, the median is taken over.
    public let priceCount: Int
    public let storeCount: Int
    public let firstDate: String
    public let lastDate: String

    public init(
        centsPerGram: Double? = nil, centsPerItem: Double? = nil, gramsPerTbsp: Double? = nil,
        priceCount: Int, storeCount: Int, firstDate: String, lastDate: String
    ) {
        self.centsPerGram = centsPerGram
        self.centsPerItem = centsPerItem
        self.gramsPerTbsp = gramsPerTbsp
        self.priceCount = priceCount
        self.storeCount = storeCount
        self.firstDate = firstDate
        self.lastDate = lastDate
    }

    /// Cost in cents of `quantity` `unit`, or nil when this price can't measure that unit.
    public func cents(for quantity: Double, unit: String) -> Int? {
        let value: Double
        switch unit {
        case "g", "ml":
            guard let perGram = centsPerGram else { return nil }
            value = perGram * quantity
        case "tbsp":
            guard let perGram = centsPerGram, let grams = gramsPerTbsp else { return nil }
            value = perGram * grams * quantity
        case "":
            guard let perItem = centsPerItem else { return nil }
            value = perItem * quantity
        default:
            return nil
        }
        return max(1, Int(value.rounded()))
    }
}

/// Where an ingredient's price comes from. Every price shown carries one of these.
public enum PriceSource: Hashable, Sendable {
    /// An illustrative price, not a measured one.
    case sample
    /// A U.S. city average retail price published by BLS.
    case usAverage(seriesId: String)
    /// The median of real US store prices from Open Prices, keyed by ingredient name.
    case store(name: String)
    /// A price the person entered themselves.
    case yours

    public var isUSAverage: Bool {
        if case .usAverage = self { return true }
        return false
    }

    public var isStore: Bool {
        if case .store = self { return true }
        return false
    }
}

/// Names every price source behind these ingredients, e.g. "US avg (BLS, Oct 2026) + sample prices".
public func priceSourceLabel(_ ingredients: [Ingredient]) -> String {
    let yours = ingredients.contains { $0.priceSource == .yours }
    let measured = ingredients.contains { $0.priceSource.isUSAverage }
    let store = ingredients.contains { $0.priceSource.isStore }
    let sample = ingredients.contains { $0.priceSource == .sample } || ingredients.isEmpty
    let month = USAveragePrices.periodLabel

    switch (yours, measured, store, sample) {
    case (false, false, false, _): return samplePriceSource
    case (false, true, false, false): return "US avg prices (BLS) · \(month)"
    case (false, false, true, false): return "US store prices (Open Prices) · \(StorePrices.periodLabel)"
    case (true, false, false, false): return "Your prices"
    default:
        var parts: [String] = []
        if yours { parts.append("Your prices") }
        if measured { parts.append("US avg (BLS, \(month))") }
        if store { parts.append("store prices (Open Prices, \(StorePrices.periodLabel))") }
        if sample { parts.append("sample prices (\(samplePriceMonth))") }
        return parts.joined(separator: " + ")
    }
}

/// Under savings totals, which mix every source: says the totals are estimates, and from when.
public let estimatedSavingsNote =
    "Estimated from US average (BLS, \(USAveragePrices.periodLabel)), US store (Open Prices, \(StorePrices.periodLabel)) "
    + "and sample (\(samplePriceMonth)) prices."

public func priceSourceLabel(meals: [Meal]) -> String {
    priceSourceLabel(meals.flatMap(\.ingredients))
}

/// One short line for tight spaces, e.g. "US avg, store and sample prices, Dec 2025–Nov 2026":
/// the same sources as `priceSourceLabel`, with a single date range covering all of them.
public func compactPriceSourceLabel(_ meals: [Meal]) -> String {
    let ingredients = meals.flatMap(\.ingredients)
    var sources: [String] = []
    var months: [String] = []
    if ingredients.contains(where: { $0.priceSource == .yours }) { sources.append("your") }
    if ingredients.contains(where: { $0.priceSource.isUSAverage }) {
        sources.append("US avg")
        months.append(USAveragePrices.periodLabel)
    }
    if ingredients.contains(where: { $0.priceSource.isStore }) {
        sources.append("store")
        months.append(StorePrices.periodLabel)
    }
    if ingredients.contains(where: { $0.priceSource == .sample }) || ingredients.isEmpty {
        sources.append("sample")
        months.append(samplePriceMonth)
    }
    let list: String
    switch sources.count {
    case 1: list = sources[0]
    case 2: list = "\(sources[0]) and \(sources[1])"
    default: list = sources.dropLast().joined(separator: ", ") + " and " + sources.last!
    }
    return "\(list.prefix(1).uppercased() + list.dropFirst()) prices, \(monthSpan(months))"
}

/// The short label for places that repeat it, like each craving row in Browse: "est. prices,
/// Nov 2026" (the most recent month), or "your + est. prices, Nov 2026". The full source sits once nearby.
public func shortPriceSourceLabel(_ meals: [Meal]) -> String {
    let span = compactPriceSourceLabel(meals).components(separatedBy: ", ").last ?? ""
    let latest = span.components(separatedBy: "–").last ?? span
    let yours = meals.flatMap(\.ingredients).contains { $0.priceSource == .yours }
    return "\(yours ? "your + est." : "est.") prices, \(latest)"
}

/// "Oct 2026" or "Dec 2025–Nov 2026" from labels like "Oct 2026" and "Dec 2025–Nov 2026".
private func monthSpan(_ labels: [String]) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "MMM yyyy"
    var dates: [Date] = []
    for label in labels {
        let parts = label.components(separatedBy: "–")
        if parts.count == 2 {
            // "Dec 2025–Nov 2026" or "Jun–Nov 2026"
            let end = parts[1]
            let start = parts[0].contains(" ") ? parts[0] : parts[0] + " " + end.suffix(4)
            dates += [start, end].compactMap { formatter.date(from: $0) }
        } else if let date = formatter.date(from: label) {
            dates.append(date)
        }
    }
    guard let first = dates.min(), let last = dates.max() else { return labels.first ?? "" }
    let a = formatter.string(from: first), b = formatter.string(from: last)
    return a == b ? a : "\(a)–\(b)"
}
