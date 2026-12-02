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

/// Where an ingredient's price comes from. Every price shown carries one of these.
public enum PriceSource: Hashable, Sendable {
    /// An illustrative price, not a measured one.
    case sample
    /// A U.S. city average retail price published by BLS.
    case usAverage(seriesId: String)
    /// A price the person entered themselves.
    case yours

    public var isUSAverage: Bool {
        if case .usAverage = self { return true }
        return false
    }
}

/// Names every price source behind these ingredients, e.g. "US avg (BLS, Oct 2026) + sample prices".
public func priceSourceLabel(_ ingredients: [Ingredient]) -> String {
    let yours = ingredients.contains { $0.priceSource == .yours }
    let measured = ingredients.contains { $0.priceSource.isUSAverage }
    let sample = ingredients.contains { $0.priceSource == .sample } || ingredients.isEmpty
    let month = USAveragePrices.periodLabel

    switch (yours, measured, sample) {
    case (false, false, _): return samplePriceSource
    case (false, true, false): return "US avg prices (BLS) · \(month)"
    case (true, false, false): return "Your prices"
    default:
        var parts: [String] = []
        if yours { parts.append("Your prices") }
        if measured { parts.append("US avg (BLS, \(month))") }
        if sample { parts.append("sample prices (\(samplePriceMonth))") }
        return parts.joined(separator: " + ")
    }
}

/// Under savings totals, which mix every source: says the totals are estimates, and from when.
public let estimatedSavingsNote =
    "Estimated from US average (BLS, \(USAveragePrices.periodLabel)) and sample (\(samplePriceMonth)) prices."

public func priceSourceLabel(meals: [Meal]) -> String {
    priceSourceLabel(meals.flatMap(\.ingredients))
}
