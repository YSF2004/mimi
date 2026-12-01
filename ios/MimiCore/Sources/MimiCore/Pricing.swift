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

    public var isUSAverage: Bool {
        if case .usAverage = self { return true }
        return false
    }
}

/// "Sample prices · Nov 2026", "US avg prices (BLS) · Oct 2026", or both, for whatever ingredients are shown.
public func priceSourceLabel(_ ingredients: [Ingredient]) -> String {
    let measured = ingredients.filter { $0.priceSource.isUSAverage }.count
    if measured == 0 { return samplePriceSource }
    if measured == ingredients.count { return "US avg prices (BLS) · \(USAveragePrices.periodLabel)" }
    return "US avg (BLS, \(USAveragePrices.periodLabel)) + sample prices"
}

public func priceSourceLabel(meals: [Meal]) -> String {
    priceSourceLabel(meals.flatMap(\.ingredients))
}
