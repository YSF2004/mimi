import XCTest
@testable import MimiCore

final class SwapLedgerTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }
    private func day(_ d: Int, hour: Int = 18) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))!
    }
    private func meal(_ id: String) -> Meal { Fixtures.meals.first { $0.id == id }! }

    func testRecordsTheSavingFromTheMealData() {
        var ledger = SwapLedger()
        XCTAssertTrue(ledger.record(original: meal("miso-salmon-bowl"), swap: meal("sesame-tofu-bowl"), on: day(1), calendar: calendar))
        let saved = compareMeals(meal("miso-salmon-bowl"), meal("sesame-tofu-bowl")).priceSavingsCents
        XCTAssertGreaterThan(saved, 0)
        XCTAssertEqual(ledger.entries.first?.savedCents, saved)
        XCTAssertEqual(ledger.summary(today: day(1), calendar: calendar).totalSavedCents, saved)
    }

    func testSameSwapTwiceInOneDayCountsOnce() {
        var ledger = SwapLedger()
        ledger.record(original: meal("miso-salmon-bowl"), swap: meal("sesame-tofu-bowl"), on: day(1, hour: 18), calendar: calendar)
        XCTAssertFalse(ledger.record(original: meal("miso-salmon-bowl"), swap: meal("sesame-tofu-bowl"), on: day(1, hour: 20), calendar: calendar))
        XCTAssertEqual(ledger.summary(today: day(1), calendar: calendar).swapCount, 1)
    }

    func testKeepingTheOriginalSavesNothingAndIsNotRecorded() {
        var ledger = SwapLedger()
        XCTAssertFalse(ledger.record(original: meal("miso-salmon-bowl"), swap: meal("miso-salmon-bowl"), on: day(1), calendar: calendar))
        XCTAssertTrue(ledger.entries.isEmpty)
    }

    func testStreakCountsConsecutiveDaysEndingTodayOrYesterday() {
        var ledger = SwapLedger()
        ledger.record(original: meal("miso-salmon-bowl"), swap: meal("sesame-tofu-bowl"), on: day(1), calendar: calendar)
        ledger.record(original: meal("turkey-chili"), swap: meal("red-lentil-stew"), on: day(2), calendar: calendar)
        ledger.record(original: meal("beef-steak-bowl"), swap: meal("shrimp-stir-fry"), on: day(3), calendar: calendar)

        XCTAssertEqual(ledger.summary(today: day(3), calendar: calendar).streakDays, 3)
        XCTAssertEqual(ledger.summary(today: day(4), calendar: calendar).streakDays, 3, "a streak survives until tonight's swap")
        XCTAssertEqual(ledger.summary(today: day(5), calendar: calendar).streakDays, 0, "a missed day breaks it")
        XCTAssertEqual(ledger.summary(today: day(3), calendar: calendar).totalSavedCents,
            [("miso-salmon-bowl", "sesame-tofu-bowl"), ("turkey-chili", "red-lentil-stew"), ("beef-steak-bowl", "shrimp-stir-fry")]
                .reduce(0) { $0 + compareMeals(meal($1.0), meal($1.1)).priceSavingsCents })
    }
}

final class SwapLedgerUndoTests: XCTestCase {
    func testUndoRemovesOnlyThatSwap() {
        let salmon = Fixtures.meals.first { $0.id == "miso-salmon-bowl" }!
        let tofu = Fixtures.meals.first { $0.id == "sesame-tofu-bowl" }!
        let fajita = Fixtures.meals.first { $0.id == "chicken-fajita-bowl" }!
        let tacos = Fixtures.meals.first { $0.id == "black-bean-tacos" }!
        var ledger = SwapLedger()
        let now = Date()
        ledger.record(original: salmon, swap: tofu, on: now)
        ledger.record(original: fajita, swap: tacos, on: now)
        XCTAssertTrue(ledger.remove(originalId: fajita.id, swapId: tacos.id, on: now))
        XCTAssertEqual(ledger.entries.map(\.swapId), [tofu.id])
        XCTAssertFalse(ledger.remove(originalId: fajita.id, swapId: tacos.id, on: now))
    }
}
