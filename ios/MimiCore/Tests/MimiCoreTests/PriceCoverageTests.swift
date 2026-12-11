import XCTest
@testable import MimiCore

/// Price honesty: how much of Mimi's prices are measured rather than samples, and whether the
/// measured data is recent enough for the "Est. prices, <month>" label to be fair.
final class PriceCoverageTests: XCTestCase {
    /// Sample-priced ingredients may only go down. Lower it when a refresh replaces more samples.
    private let maxSampleIngredients = 36

    /// Measured prices older than this many months fail the build: time to run the fetch tools.
    private let maxMonthsOld = 4

    private func kind(_ source: PriceSource) -> String {
        switch source {
        case .sample: return "sample"
        case .usAverage: return "BLS"
        case .store: return "Open Prices"
        case .yours: return "yours"
        }
    }

    /// Prints where the prices come from, by ingredient and by share of what the meals cost, and
    /// keeps sample prices from creeping back.
    func testCoverage() {
        var kindByName: [String: String] = [:]
        var centsByName: [String: Int] = [:]
        var centsByKind: [String: Int] = [:]
        for ingredient in Fixtures.meals.flatMap(\.ingredients) {
            let k = kind(ingredient.priceSource)
            kindByName[ingredient.name] = k
            centsByName[ingredient.name, default: 0] += ingredient.priceCentsPerServing
            centsByKind[k, default: 0] += ingredient.priceCentsPerServing
        }
        let totalCents = max(1, centsByKind.values.reduce(0, +))
        var countByKind: [String: Int] = [:]
        for k in kindByName.values { countByKind[k, default: 0] += 1 }
        for k in ["BLS", "Open Prices", "sample"] {
            let share = Int((Double(centsByKind[k, default: 0]) / Double(totalCents) * 100).rounded())
            print("PRICES \(k): \(countByKind[k, default: 0]) of \(kindByName.count) ingredients, \(share)% of cost")
        }
        let samples = kindByName.filter { $0.value == "sample" }.keys
            .sorted { centsByName[$0, default: 0] > centsByName[$1, default: 0] }
        print("PRICES samples by cost: " + samples.map { "\($0) \(centsByName[$0, default: 0])¢" }.joined(separator: ", "))
        XCTAssertLessThanOrEqual(samples.count, maxSampleIngredients, "More sample prices than before")
    }

    func testUSAveragesAreRecent() {
        let period = USAveragePrices.Series.chickenBreast.period
        XCTAssertLessThanOrEqual(monthsOld(period), maxMonthsOld,
                                 "BLS prices are from \(period). Run: python3 ios/tools/fetch_us_prices.py")
    }

    func testStorePricesAreRecent() {
        let newest = StorePrices.byName.values.map(\.lastDate).max() ?? "2000-01-01"
        XCTAssertLessThanOrEqual(monthsOld(String(newest.prefix(7))), maxMonthsOld,
                                 "Open Prices data ends \(newest). Run: python3 ios/tools/fetch_store_prices.py")
    }

    /// Whole months from "yyyy-MM" to today.
    private func monthsOld(_ yearMonth: String) -> Int {
        let parts = yearMonth.split(separator: "-").compactMap { Int($0) }
        guard parts.count >= 2 else { return Int.max }
        let now = Calendar(identifier: .gregorian).dateComponents([.year, .month], from: Date())
        return ((now.year ?? 0) - parts[0]) * 12 + ((now.month ?? 0) - parts[1])
    }
}
