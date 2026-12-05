import Foundation

/// The four U.S. Census regions, the ones BLS publishes regional average prices for. Mimi
/// prices each ingredient from the closest good data for the person's region (see `applyingRegion`).
public enum PriceRegion: String, CaseIterable, Codable, Hashable, Sendable {
    case northeast, midwest, south, west

    public var name: String {
        switch self {
        case .northeast: "Northeast"
        case .midwest: "Midwest"
        case .south: "South"
        case .west: "West"
        }
    }

    /// The BLS area code inside a regional series id: APU0300703112 is ground beef in the South.
    var blsAreaCode: String {
        switch self {
        case .northeast: "0100"
        case .midwest: "0200"
        case .south: "0300"
        case .west: "0400"
        }
    }

    /// The region a BLS series id is for, or nil for the U.S. city average (APU0000…).
    public init?(blsSeriesId: String) {
        guard let region = PriceRegion.allCases.first(where: { blsSeriesId.hasPrefix("APU" + $0.blsAreaCode) }) else { return nil }
        self = region
    }

    /// The region of a U.S. state or DC, from its two-letter postal code.
    public init?(stateCode: String) {
        guard let region = PriceRegion.statesByRegion.first(where: { $0.value.contains(stateCode.uppercased()) })?.key else { return nil }
        self = region
    }

    /// The region of a U.S. state or DC from its full name ("California"), as some geocoders give it.
    public init?(stateName: String) {
        guard let code = PriceRegion.stateCodes[stateName] else { return nil }
        self.init(stateCode: code)
    }

    /// A few states, as a hint under each region's name.
    public var exampleStates: String {
        switch self {
        case .northeast: "New York, Pennsylvania, Massachusetts, New Jersey…"
        case .midwest: "Illinois, Ohio, Michigan, Minnesota…"
        case .south: "Texas, Florida, Georgia, North Carolina…"
        case .west: "California, Washington, Arizona, Colorado…"
        }
    }

    static let stateCodes: [String: String] = [
        "Alabama": "AL", "Alaska": "AK", "Arizona": "AZ", "Arkansas": "AR", "California": "CA", "Colorado": "CO",
        "Connecticut": "CT", "Delaware": "DE", "District of Columbia": "DC", "Florida": "FL", "Georgia": "GA",
        "Hawaii": "HI", "Idaho": "ID", "Illinois": "IL", "Indiana": "IN", "Iowa": "IA", "Kansas": "KS",
        "Kentucky": "KY", "Louisiana": "LA", "Maine": "ME", "Maryland": "MD", "Massachusetts": "MA",
        "Michigan": "MI", "Minnesota": "MN", "Mississippi": "MS", "Missouri": "MO", "Montana": "MT",
        "Nebraska": "NE", "Nevada": "NV", "New Hampshire": "NH", "New Jersey": "NJ", "New Mexico": "NM",
        "New York": "NY", "North Carolina": "NC", "North Dakota": "ND", "Ohio": "OH", "Oklahoma": "OK",
        "Oregon": "OR", "Pennsylvania": "PA", "Rhode Island": "RI", "South Carolina": "SC", "South Dakota": "SD",
        "Tennessee": "TN", "Texas": "TX", "Utah": "UT", "Vermont": "VT", "Virginia": "VA", "Washington": "WA",
        "West Virginia": "WV", "Wisconsin": "WI", "Wyoming": "WY",
    ]

    public static let statesByRegion: [PriceRegion: Set<String>] = [
        .northeast: ["CT", "ME", "MA", "NH", "RI", "VT", "NJ", "NY", "PA"],
        .midwest: ["IL", "IN", "MI", "OH", "WI", "IA", "KS", "MN", "MO", "NE", "ND", "SD"],
        .south: ["DE", "FL", "GA", "MD", "NC", "SC", "VA", "DC", "WV", "AL", "KY", "MS", "TN", "AR", "LA", "OK", "TX"],
        .west: ["AZ", "CO", "ID", "MT", "NV", "NM", "UT", "WY", "AK", "CA", "HI", "OR", "WA"],
    ]
}

extension USAveragePrices {
    /// Every series by its (national) id.
    static let byId: [String: USAveragePrice] = Dictionary(uniqueKeysWithValues: all.map { ($0.seriesId, $0) })
}

extension Ingredient {
    /// This ingredient priced from the closest good data for `region`:
    /// - priced from BLS: the region's BLS average when BLS publishes one, else the U.S. average.
    ///   BLS is a statistical sample of stores, so crowd-logged prices never replace it;
    /// - otherwise: the median of real store prices logged in the region (Open Prices) when the
    ///   region alone has enough, else its U.S. store median or sample price, unchanged.
    /// Prices the person entered stay theirs.
    public func priced(in region: PriceRegion) -> Ingredient {
        switch priceSource {
        case .yours:
            return self
        case .usAverage(let id):
            guard let series = USAveragePrices.byId[id], let dollars = series.regional[region], series.dollars > 0 else { return self }
            let cents = max(1, Int((Double(priceCentsPerServing) * dollars / series.dollars).rounded()))
            return repriced(cents, .usAverage(seriesId: id.replacingOccurrences(of: "APU0000", with: "APU" + region.blsAreaCode)))
        case .store, .sample:
            guard let local = StorePrices.byRegion[region]?[name],
                  let cents = local.cents(for: quantityPerServing / purchaseYield, unit: unit) else { return self }
            return repriced(cents, .store(name: name, region: region))
        }
    }

    private func repriced(_ cents: Int, _ source: PriceSource) -> Ingredient {
        Ingredient(
            id: id, name: name, quantityPerServing: quantityPerServing, unit: unit,
            priceCentsPerServing: cents, priceSource: source, purchaseYield: purchaseYield
        )
    }
}

extension Meal {
    /// The same meal priced for a region; total and source label follow.
    public func priced(in region: PriceRegion) -> Meal {
        Meal(
            id: id, name: name, description: description, photo: photo, tags: tags,
            timeMinutes: timeMinutes, proteinG: proteinG, kcal: kcal,
            ingredients: ingredients.map { $0.priced(in: region) },
            note: note, craving: craving
        )
    }
}

/// Meals priced for the person's region, or unchanged (national prices) when it isn't known.
public func applyingRegion(_ meals: [Meal], _ region: PriceRegion?) -> [Meal] {
    guard let region else { return meals }
    return meals.map { $0.priced(in: region) }
}

extension PriceSource {
    /// The region this price is for, or nil for a national (or sample, or your own) price.
    public var region: PriceRegion? {
        switch self {
        case .usAverage(let id): PriceRegion(blsSeriesId: id)
        case .store(_, let region): region
        case .sample, .yours: nil
        }
    }

    /// "US" or the region's name, for labels.
    public var scopeName: String { region?.name ?? "US" }

    /// The store median behind a store price: the region's, or the national one.
    public var storePrice: StorePrice? {
        guard case .store(let name, let region) = self else { return nil }
        if let region { return StorePrices.byRegion[region]?[name] }
        return StorePrices.byName[name]
    }
}

/// "US", "South" or "South + US": where the prices of one kind among these ingredients are for.
func scope(_ items: [Ingredient]) -> String { scope(sources: items.map(\.priceSource)) }

func scope(sources: [PriceSource]) -> String {
    let names = Set(sources.map(\.scopeName))
    if names.count <= 1 { return names.first ?? "US" }
    return names.filter { $0 != "US" }.sorted().joined(separator: " + ") + " + US"
}
