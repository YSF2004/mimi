import XCTest
@testable import MimiCore

final class ReceiptTests: XCTestCase {
    private func meal(_ id: String) -> Meal { Fixtures.meals.first { $0.id == id }! }

    func testSwapPairsOpenOnFeaturedAndAllQualify() {
        let expectedFeaturedSwap: [Goal: String] = [
            .protein: "turkey-chili", .budget: "sesame-tofu-bowl", .speed: "shrimp-stir-fry",
        ]
        for (goal, swapId) in expectedFeaturedSwap {
            let pairs = swapPairs(Fixtures.meals, goal: goal)
            XCTAssertEqual(pairs.first?.original.id, "miso-salmon-bowl", "goal \(goal)")
            XCTAssertEqual(pairs.first?.swap.id, swapId, "goal \(goal)")
            XCTAssertGreaterThan(pairs.count, 1)
            for pair in pairs {
                let c = compareMeals(pair.original, pair.swap)
                XCTAssertGreaterThanOrEqual(c.proteinRetainedPct, 70)
                XCTAssertGreaterThan(c.priceSavingsCents, 0)
            }
        }
    }

    func testSwapPairsDefaultToProteinGoal() {
        XCTAssertEqual(swapPairs(Fixtures.meals), swapPairs(Fixtures.meals, goal: .protein))
    }

    func testReceiptFiguresComeFromTheData() {
        let receipt = buildReceipt(original: meal("miso-salmon-bowl"), swap: meal("sesame-tofu-bowl"), dateLabel: "TUE, DEC 01")

        XCTAssertEqual(receipt.items.map(\.name), ["Miso salmon bowl", "Sesame tofu bowl"])
        XCTAssertEqual(receipt.items.map(\.price), ["$4.85", "$2.95"])
        XCTAssertEqual(receipt.items.map(\.struck), [true, false])
        XCTAssertEqual(receipt.rows.map(\.change), ["32g → 24g", "25 min → 30 min", "$4.85 → $2.95"])
        XCTAssertEqual(receipt.rows.map(\.delta), ["75% kept", "+5 min", "39% less"])
        XCTAssertEqual(receipt.savings, "$1.90")
    }

    func testDisclosureSurvivesInFinePrintAndShareText() {
        let receipt = buildReceipt(original: meal("miso-salmon-bowl"), swap: meal("sesame-tofu-bowl"), dateLabel: "")
        XCTAssertTrue(receipt.finePrint.contains("Sample prices · Nov 2026"))
        XCTAssertTrue(receipt.shareText.contains("kept 75% of the protein and saved $1.90 (39% less)"))
        XCTAssertTrue(receipt.shareText.contains("Sample prices · Nov 2026"))
    }
}

final class SwapHeadlineTests: XCTestCase {
    private func meal(_ id: String) -> Meal { Fixtures.meals.first { $0.id == id }! }

    func testProteinAndBudgetLeadWithProteinKept() {
        let h = swapHeadline(original: meal("miso-salmon-bowl"), swap: meal("turkey-chili"), goal: .protein)
        XCTAssertEqual(h, SwapHeadline(savings: "$1.45", detail: "and keep 94% of the protein."))
        let b = swapHeadline(original: meal("miso-salmon-bowl"), swap: meal("sesame-tofu-bowl"), goal: .budget)
        XCTAssertEqual(b, SwapHeadline(savings: "$1.90", detail: "and keep 75% of the protein."))
    }

    func testSpeedLeadsWithTimeWhenFaster() {
        let h = swapHeadline(original: meal("miso-salmon-bowl"), swap: meal("shrimp-stir-fry"), goal: .speed)
        XCTAssertEqual(h, SwapHeadline(savings: "$0.45", detail: "and it’s ready 7 min sooner."))
    }

    func testSpeedFallsBackToProteinWhenNotFaster() {
        let h = swapHeadline(original: meal("miso-salmon-bowl"), swap: meal("turkey-chili"), goal: .speed)
        XCTAssertEqual(h.detail, "and keep 94% of the protein.")
    }
}
