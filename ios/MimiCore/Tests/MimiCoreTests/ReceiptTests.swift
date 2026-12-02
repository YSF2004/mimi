import XCTest
@testable import MimiCore

final class ReceiptTests: XCTestCase {
    private func meal(_ id: String) -> Meal { Fixtures.meals.first { $0.id == id }! }

    func testSwapPairsOpenOnFeaturedAndAllQualify() {
        let pairs = swapPairs(Fixtures.meals)
        XCTAssertEqual(pairs.first?.original.id, "miso-salmon-bowl")
        XCTAssertEqual(pairs.first?.swap.id, "sesame-tofu-bowl")
        XCTAssertGreaterThan(pairs.count, 1)
        for pair in pairs {
            let c = compareMeals(pair.original, pair.swap)
            XCTAssertGreaterThanOrEqual(c.proteinRetainedPct, 70)
            XCTAssertGreaterThan(c.priceSavingsCents, 0)
        }
    }

    func testReceiptFiguresComeFromTheData() {
        let salmon = meal("miso-salmon-bowl"), tofu = meal("sesame-tofu-bowl")
        let receipt = buildReceipt(original: salmon, swap: tofu, dateLabel: "TUE, DEC 01")
        let before = Format.money(salmon.priceCentsPerServing), after = Format.money(tofu.priceCentsPerServing)
        let c = compareMeals(salmon, tofu)

        XCTAssertEqual(receipt.items.map(\.name), ["Miso salmon bowl", "Sesame tofu bowl"])
        XCTAssertEqual(receipt.items.map(\.price), [before, after])
        XCTAssertEqual(receipt.items.map(\.struck), [true, false])
        XCTAssertEqual(receipt.rows.map(\.change), ["32g → 24g", "25 min → 30 min", "\(before) → \(after)"])
        XCTAssertEqual(receipt.rows.map(\.delta), ["75% kept", "+5 min", "\(c.priceSavingsPct)% less"])
        XCTAssertEqual(receipt.savings, Format.money(c.priceSavingsCents))
    }

    func testDisclosureSurvivesInFinePrintAndShareText() {
        let salmon = meal("miso-salmon-bowl"), tofu = meal("sesame-tofu-bowl")
        let receipt = buildReceipt(original: salmon, swap: tofu, dateLabel: "")
        let c = compareMeals(salmon, tofu)
        let label = priceSourceLabel(meals: [salmon, tofu])
        XCTAssertTrue(label.contains("store prices (Open Prices, \(StorePrices.periodLabel))"))
        XCTAssertTrue(receipt.finePrint.contains(label))
        XCTAssertTrue(receipt.shareText.contains(
            "kept 75% of the protein and saved \(Format.money(c.priceSavingsCents)) (\(c.priceSavingsPct)% less)"
        ))
        XCTAssertTrue(receipt.shareText.contains(label))
    }
}

final class ProteinDeltaTests: XCTestCase {
    func testMoreProteinShowsGramsNotAPercentOver100() {
        let low = Fixtures.meals.min { $0.proteinG < $1.proteinG }!
        let high = Fixtures.meals.max { $0.proteinG < $1.proteinG }!
        let gain = (high.proteinG - low.proteinG).rounded()
        XCTAssertEqual(proteinDelta(low, high), "+\(Format.number(gain))g")
        XCTAssertTrue(buildReceipt(original: low, swap: high, dateLabel: "").rows[0].delta.hasSuffix(" more"))
    }

    func testLessProteinShowsPercentKept() {
        let low = Fixtures.meals.min { $0.proteinG < $1.proteinG }!
        let high = Fixtures.meals.max { $0.proteinG < $1.proteinG }!
        XCTAssertEqual(proteinDelta(high, low), "\(compareMeals(high, low).proteinRetainedPct)%")
        XCTAssertEqual(proteinGainG(high, low), 0)
    }
}
