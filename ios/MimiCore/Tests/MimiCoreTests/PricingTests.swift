import XCTest
@testable import MimiCore

final class PricingTests: XCTestCase {
    func testUnitConversions() {
        let perLb = USAveragePrice(seriesId: "x", title: "", period: "2026-10", dollars: 4.536, perGrams: 453.6)
        XCTAssertEqual(perLb.cents(for: 100), 100, "$4.536/lb is exactly 1¢ a gram")
        let perDozen = USAveragePrice(seriesId: "y", title: "", period: "2026-10", dollars: 2.40, perCount: 12)
        XCTAssertEqual(perDozen.cents(for: 2), 40)
    }

    func testLabelsNameEverySourceInUse() {
        let sample = Ingredient(id: "a", name: "Tofu", quantityPerServing: 1, unit: "", priceCentsPerServing: 100)
        let measured = Ingredient(
            id: "b", name: "Eggs", quantityPerServing: 2, unit: "", priceCentsPerServing: 39,
            priceSource: .usAverage(seriesId: USAveragePrices.Series.eggs.seriesId)
        )
        let month = USAveragePrices.periodLabel
        XCTAssertEqual(priceSourceLabel([sample]), samplePriceSource)
        XCTAssertEqual(priceSourceLabel([measured]), "US avg prices (BLS) · \(month)")
        XCTAssertEqual(priceSourceLabel([sample, measured]), "US avg (BLS, \(month)) + sample prices (\(samplePriceMonth))")
    }

    func testMeasuredPricesTraceToAPublishedSeries() {
        let published = Set(USAveragePrices.all.map(\.seriesId))
        let measured = Fixtures.meals.flatMap(\.ingredients).filter(\.priceSource.isUSAverage)
        XCTAssertFalse(measured.isEmpty)
        for item in measured {
            guard case .usAverage(let id) = item.priceSource else { continue }
            XCTAssertTrue(published.contains(id), "\(item.name) cites unknown series \(id)")
        }
    }

    func testGroceryRowsKeepTheirSource() {
        let fajita = Fixtures.meals.first { $0.id == "chicken-fajita-bowl" }!
        let rows = buildList([fajita, fajita], servings: 1).rows
        XCTAssertTrue(rows.first { $0.name == "Chicken breast" }!.priceSource.isUSAverage)
        XCTAssertEqual(rows.first { $0.name == "Salsa" }?.priceSource, .store(name: "Salsa"))
        XCTAssertEqual(rows.first { $0.name == "Lime wedge" }?.priceSource, .store(name: "Lime wedge"))
        XCTAssertEqual(rows.first { $0.name == "Bell pepper" }?.priceSource, .sample)
    }
}

final class StorePriceTests: XCTestCase {
    func testConvertsGramsTablespoonsAndItems() {
        let perGram = StorePrice(centsPerGram: 0.5, gramsPerTbsp: 14, priceCount: 5, storeCount: 3, firstDate: "2026-01-01", lastDate: "2026-11-01")
        XCTAssertEqual(perGram.cents(for: 100, unit: "g"), 50)
        XCTAssertEqual(perGram.cents(for: 2, unit: "tbsp"), 14)
        XCTAssertNil(perGram.cents(for: 1, unit: ""))
        let perItem = StorePrice(centsPerItem: 137, priceCount: 18, storeCount: 12, firstDate: "2026-01-01", lastDate: "2026-11-01")
        XCTAssertEqual(perItem.cents(for: 0.5, unit: ""), 69)
        XCTAssertNil(perItem.cents(for: 100, unit: "g"))
    }

    func testStorePricedIngredientsAreLabelledAndBackedByEnoughPrices() {
        let stored = Fixtures.meals.flatMap(\.ingredients).filter { $0.priceSource.isStore }
        XCTAssertFalse(stored.isEmpty)
        for ingredient in stored {
            let price = StorePrices.byName[ingredient.name]
            XCTAssertNotNil(price, ingredient.name)
            XCTAssertGreaterThanOrEqual(price?.priceCount ?? 0, 3, ingredient.name)
            XCTAssertGreaterThanOrEqual(price?.storeCount ?? 0, 2, ingredient.name)
        }
        let meal = Fixtures.meals.first { $0.ingredients.contains { $0.priceSource.isStore } }!
        XCTAssertTrue(meal.priceSource.contains("Open Prices"))
        XCTAssertTrue(meal.priceSource.contains(StorePrices.periodLabel))
    }
}

final class PriceSourceLineTests: XCTestCase {
    func testOnePlainLineWithTheNewestMonth() {
        let meal = Fixtures.meals.first { m in
            m.ingredients.contains { $0.priceSource.isStore } && m.ingredients.contains { $0.priceSource.isUSAverage }
                && m.ingredients.contains { $0.priceSource == .sample }
        }!
        let line = priceSourceLine(meals: [meal])
        XCTAssertTrue(line.hasPrefix("Est. prices, "), line)
        XCTAssertFalse(line.contains("–"), line)
    }

    func testSampleOnly() {
        let meal = Fixtures.meals.first { $0.ingredients.allSatisfy { $0.priceSource == .sample } }
        if let meal { XCTAssertEqual(priceSourceLine(meals: [meal]), "Est. prices, \(samplePriceMonth)") }
    }
}

final class PickPromiseTests: XCTestCase {
    func testEveryPickKeepsThePromiseInEveryRegion() {
        for region in [nil] + PriceRegion.allCases.map(Optional.some) {
            let pairs = swapPairs(applyingRegion(Fixtures.meals, region))
            XCTAssertGreaterThanOrEqual(Set(pairs.map(\.swap.id)).count, 15, "\(String(describing: region))")
            XCTAssertTrue(pairs.allSatisfy { PickPromise.holds(for: $0.swap) })
        }
    }
}
