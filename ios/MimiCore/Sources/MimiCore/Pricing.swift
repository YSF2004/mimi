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
    /// The same average in each Census region BLS publishes it for, in the same month.
    public let regional: [PriceRegion: Double]

    public init(
        seriesId: String, title: String, period: String, dollars: Double,
        perGrams: Double? = nil, perCount: Double? = nil, regional: [PriceRegion: Double] = [:]
    ) {
        self.seriesId = seriesId
        self.title = title
        self.period = period
        self.dollars = dollars
        self.perGrams = perGrams
        self.perCount = perCount
        self.regional = regional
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
    /// For ingredients counted in pieces but priced by weight (a pita, a clove of garlic): grams in one.
    public let gramsPerItem: Double?
    /// How many real prices, from how many stores, the median is taken over.
    public let priceCount: Int
    public let storeCount: Int
    public let firstDate: String
    public let lastDate: String

    public init(
        centsPerGram: Double? = nil, centsPerItem: Double? = nil, gramsPerTbsp: Double? = nil,
        gramsPerItem: Double? = nil, priceCount: Int, storeCount: Int, firstDate: String, lastDate: String
    ) {
        self.centsPerGram = centsPerGram
        self.centsPerItem = centsPerItem
        self.gramsPerTbsp = gramsPerTbsp
        self.gramsPerItem = gramsPerItem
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
        case "tbsp", "tsp":
            guard let perGram = centsPerGram, let grams = gramsPerTbsp else { return nil }
            value = perGram * grams * quantity / (unit == "tsp" ? 3 : 1)
        case "", "cloves":
            if let perItem = centsPerItem {
                value = perItem * quantity
            } else if let perGram = centsPerGram, let grams = gramsPerItem {
                value = perGram * grams * quantity
            } else {
                return nil
            }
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
    /// An average retail price published by BLS: the U.S. city average (APU0000…) or a Census
    /// region's (APU0100…–APU0400…).
    case usAverage(seriesId: String)
    /// The median of real US store prices from Open Prices, keyed by ingredient name: across the
    /// US, or within one region.
    case store(name: String, region: PriceRegion? = nil)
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
    let blsScope = scope(ingredients.filter(\.priceSource.isUSAverage))
    let storeScope = scope(ingredients.filter(\.priceSource.isStore))

    switch (yours, measured, store, sample) {
    case (false, false, false, _): return samplePriceSource
    case (false, true, false, false): return "\(blsScope) avg prices (BLS) · \(month)"
    case (false, false, true, false): return "\(storeScope) store prices (Open Prices) · \(StorePrices.periodLabel)"
    case (true, false, false, false): return "Your prices"
    default:
        var parts: [String] = []
        if yours { parts.append("Your prices") }
        if measured { parts.append("\(blsScope) avg (BLS, \(month))") }
        if store { parts.append("\(storeScope == "US" ? "" : storeScope + " ")store prices (Open Prices, \(StorePrices.periodLabel))") }
        if sample { parts.append("sample prices (\(samplePriceMonth))") }
        return parts.joined(separator: " + ")
    }
}

public func priceSourceLabel(meals: [Meal]) -> String {
    priceSourceLabel(meals.flatMap(\.ingredients))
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


/// The one way Mimi says where a price comes from, on every screen: shopper's words and the newest
/// month behind the prices, e.g. "Estimated from store prices and samples, Dec 2026".
public func priceSourceLine(meals: [Meal]) -> String {
    priceSourceLine(meals.flatMap(\.ingredients).map(\.priceSource))
}

public func priceSourceLine(rows: [GroceryRow]) -> String {
    priceSourceLine(rows.map(\.priceSource))
}

public func priceSourceLine(_ sources: [PriceSource]) -> String {
    var names: [String] = []
    var months: [String] = []
    if sources.contains(.yours) { names.append("your prices") }
    if sources.contains(where: \.isStore) { names.append("store prices"); months.append(StorePrices.periodLabel) }
    if sources.contains(where: \.isUSAverage) { names.append("US averages"); months.append(USAveragePrices.periodLabel) }
    if sources.contains(.sample) || names.isEmpty { names.append("samples"); months.append(samplePriceMonth) }
    let list: String
    switch names.count {
    case 1: list = names[0]
    case 2: list = "\(names[0]) and \(names[1])"
    default: list = names.dropLast().joined(separator: ", ") + " and " + names.last!
    }
    if names == ["your prices"] { return "Your prices" }
    let latest = monthSpan(months).components(separatedBy: "–").last ?? ""
    return "Estimated from \(list), \(latest)"
}
