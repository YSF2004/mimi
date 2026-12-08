import XCTest
@testable import MimiCore

final class PlanningTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }
    private func day(_ y: Int, _ m: Int, _ d: Int, hour: Int = 18) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: hour))!
    }
    private func meal(_ id: String) -> Meal { Fixtures.meals.first { $0.id == id }! }

    func testTonightRotatesDailyAndStartsOnTheFeaturedPair() {
        let pairs = swapPairs(Fixtures.meals)
        XCTAssertEqual(tonightsPair(pairs, on: day(2026, 12, 1), calendar: calendar)?.original.id, Fixtures.featuredMealId)
        let first = tonightsPair(pairs, on: day(2026, 12, 2, hour: 8), calendar: calendar)
        let later = tonightsPair(pairs, on: day(2026, 12, 2, hour: 23), calendar: calendar)
        XCTAssertEqual(first, later, "same all day")
        XCTAssertNotEqual(first, tonightsPair(pairs, on: day(2026, 12, 3), calendar: calendar))
        // Wraps around and also works before day zero.
        XCTAssertNotNil(tonightsPair(pairs, on: day(2026, 1, 1), calendar: calendar))
        XCTAssertEqual(
            tonightsPair(pairs, on: day(2026, 12, 1), calendar: calendar),
            tonightsPair(pairs, on: calendar.date(byAdding: .day, value: pairs.count, to: day(2026, 12, 1))!, calendar: calendar)
        )
        XCTAssertNil(tonightsPair([], on: day(2026, 12, 1), calendar: calendar))
    }

    func testDailyRotationKeepsStrongSwapsAndAlternatesCravings() {
        let pairs = swapPairs(Fixtures.meals)
        let rotation = dailyRotation(pairs)
        XCTAssertEqual(rotation.first?.original.id, Fixtures.featuredMealId, "featured pair opens the rotation")
        XCTAssertGreaterThanOrEqual(rotation.count, 7)
        for pair in rotation {
            let c = compareMeals(pair.original, pair.swap)
            XCTAssertGreaterThanOrEqual(c.priceSavingsCents, 100, pair.original.name)
            XCTAssertGreaterThanOrEqual(c.priceSavingsPct, 25, pair.original.name)
        }
        XCTAssertEqual(Set(rotation).count, rotation.count, "each pair once")
        // The first week never repeats a craving on back-to-back days.
        for (a, b) in zip(rotation.prefix(7), rotation.dropFirst().prefix(6)) {
            XCTAssertNotEqual(a.original.craving, b.original.craving)
        }
        // Too few strong swaps: falls back to every swap rather than showing nothing.
        let few = Array(pairs.prefix(3))
        XCTAssertEqual(Set(dailyRotation(few)), Set(few))
        XCTAssertEqual(dailyRotation([]), [])
    }

    func testRotationStartsOnThePersonsFirstDay() {
        let rotation = dailyRotation(swapPairs(Fixtures.meals))
        let firstDay = day(2027, 3, 14, hour: 9)
        XCTAssertEqual(tonightsPair(rotation, on: day(2027, 3, 14, hour: 21), from: firstDay, calendar: calendar), rotation[0])
        XCTAssertEqual(tonightsPair(rotation, on: day(2027, 3, 15), from: firstDay, calendar: calendar), rotation[1])
    }

    func testWeekPlanAddsOnceAndCapsAtSeven() {
        var plan = WeekPlan()
        XCTAssertTrue(plan.add("sesame-tofu-bowl", replacing: "miso-salmon-bowl"))
        XCTAssertFalse(plan.add("sesame-tofu-bowl", replacing: "miso-salmon-bowl"), "no duplicates")
        for meal in Fixtures.meals.prefix(10) { plan.add(meal.id, replacing: meal.id) }
        XCTAssertEqual(plan.picks.count, WeekPlan.maxDinners)
        XCTAssertTrue(plan.isFull)
        plan.remove("sesame-tofu-bowl")
        XCTAssertFalse(plan.contains("sesame-tofu-bowl"))
    }

    func testWeekListMergesSharedIngredientsAndCountsTheSaving() {
        var plan = WeekPlan()
        plan.add("sesame-tofu-bowl", replacing: "miso-salmon-bowl")
        plan.add("teriyaki-chicken-bowl", replacing: "gyudon-beef-bowl")
        let summary = weekSummary(plan, meals: Fixtures.meals, servings: 2)
        XCTAssertEqual(summary.dinners.map(\.id), ["sesame-tofu-bowl", "teriyaki-chicken-bowl"])
        XCTAssertEqual(summary.list.rows.filter { $0.name == "Cooked rice" }.count, 1, "one line of rice for both")
        let expectedOriginal = buildList([meal("miso-salmon-bowl"), meal("gyudon-beef-bowl")], servings: 2).totalCents
        XCTAssertEqual(summary.originalTotalCents, expectedOriginal)
        XCTAssertEqual(summary.savedCents, expectedOriginal - summary.list.totalCents)
        XCTAssertGreaterThan(summary.savedCents, 0)
    }

    func testMonthReceiptCountsOnlyThatMonth() {
        var ledger = SwapLedger()
        ledger.record(original: meal("miso-salmon-bowl"), swap: meal("sesame-tofu-bowl"), on: day(2026, 11, 30), calendar: calendar)
        ledger.record(original: meal("miso-salmon-bowl"), swap: meal("sesame-tofu-bowl"), on: day(2026, 12, 1), calendar: calendar)
        ledger.record(original: meal("turkey-chili"), swap: meal("three-bean-chili"), on: day(2026, 12, 3), calendar: calendar)
        let receipt = monthReceipt(ledger: ledger, meals: Fixtures.meals, month: day(2026, 12, 15), calendar: calendar)
        XCTAssertEqual(receipt.monthLabel, "December 2026")
        XCTAssertEqual(receipt.swapCount, 2)
        let expected = compareMeals(meal("miso-salmon-bowl"), meal("sesame-tofu-bowl")).priceSavingsCents
            + compareMeals(meal("turkey-chili"), meal("three-bean-chili")).priceSavingsCents
        XCTAssertEqual(receipt.totalSavedCents, expected)
        let pcts = [compareMeals(meal("miso-salmon-bowl"), meal("sesame-tofu-bowl")).proteinRetainedPct,
                    compareMeals(meal("turkey-chili"), meal("three-bean-chili")).proteinRetainedPct]
        XCTAssertEqual(receipt.averageProteinKeptPct, Int((Double(pcts.reduce(0, +)) / 2).rounded()))
        XCTAssertEqual(monthReceipt(ledger: SwapLedger(), meals: Fixtures.meals, month: day(2026, 12, 1)).averageProteinKeptPct, 0)
    }

    func testWidgetSnapshotRoundTripsThroughSharedDefaults() {
        let defaults = UserDefaults(suiteName: "mimi.tests.\(UUID().uuidString)")!
        XCTAssertEqual(SharedStore.read(defaults), .empty)
        let snapshot = WidgetSnapshot(
            preferences: Preferences(goal: .protein, skips: [.fishSeafood]),
            userPrices: UserPrices(), firstDay: Date(timeIntervalSince1970: 1_796_000_000)
        )
        SharedStore.write(snapshot, to: defaults)
        XCTAssertEqual(SharedStore.read(defaults), snapshot)
    }
}

final class UniqueSwapsTests: XCTestCase {
    func testEachDishOnceTodaysPickFirstBestSavingKept() {
        let pairs = swapPairs(Fixtures.meals)
        let start = tonightsIndex(count: pairs.count, on: Date(timeIntervalSince1970: 1_796_000_000))
        let ordered = Array(pairs[start...] + pairs[..<start])
        let unique = uniqueSwaps(ordered)

        XCTAssertEqual(unique.first?.original.id, ordered.first?.original.id)
        XCTAssertEqual(Set(unique.map(\.swap.id)).count, unique.count, "a dish shows twice")
        XCTAssertEqual(Set(unique.map(\.swap.id)), Set(ordered.map(\.swap.id)), "a dish went missing")
        for pair in unique.dropFirst() {
            let saving = compareMeals(pair.original, pair.swap).priceSavingsCents
            for other in ordered where other.swap.id == pair.swap.id {
                XCTAssertGreaterThanOrEqual(saving, compareMeals(other.original, other.swap).priceSavingsCents, pair.swap.name)
            }
        }
    }
}
