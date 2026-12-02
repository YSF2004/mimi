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
        XCTAssertEqual(rows.first { $0.name == "Salsa" }?.priceSource, .sample)
    }
}
