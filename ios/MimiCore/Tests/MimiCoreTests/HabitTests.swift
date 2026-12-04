import XCTest
@testable import MimiCore

final class HabitTests: XCTestCase {
    var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/New_York")!
        c.locale = Locale(identifier: "en_US")
        c.firstWeekday = 1
        return c
    }()

    func day(_ d: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: d, hour: 19))!
    }

    func testSwapDaysMarksThisWeekOnly() {
        // Dec 6 2026 is a Sunday; Dec 3 (Thu) is in the week before.
        var ledger = SwapLedger()
        let a = meal("a", proteinG: 30, priceCents: 500)
        let b = meal("b", proteinG: 30, priceCents: 300)
        let c = meal("c", proteinG: 30, priceCents: 250)
        ledger.record(original: a, swap: b, on: day(3), calendar: calendar)
        ledger.record(original: a, swap: b, on: day(7), calendar: calendar)
        ledger.record(original: a, swap: c, on: day(7), calendar: calendar)
        ledger.record(original: a, swap: b, on: day(9), calendar: calendar)

        let week = swapDays(ledger, weekOf: day(9), calendar: calendar)
        XCTAssertEqual(week, [false, true, false, true, false, false, false])
        XCTAssertEqual(swapDays(SwapLedger(), weekOf: day(9), calendar: calendar), Array(repeating: false, count: 7))
    }

    func testDinnerProgress() {
        let p = dinnerProgress(savedCents: 730, dinnerCents: 300)
        XCTAssertEqual(p.dinners, 2)
        XCTAssertEqual(p.towardNextCents, 130)
        XCTAssertEqual(p.leftForNextCents, 170)
        XCTAssertEqual(p.fraction, 130.0 / 300.0, accuracy: 0.0001)
        XCTAssertEqual(dinnerProgress(savedCents: 0, dinnerCents: 0).dinners, 0)
        XCTAssertEqual(dinnerProgress(savedCents: -50, dinnerCents: 300).towardNextCents, 0)
    }

    func testTypicalDinnerIsTheMedian() {
        XCTAssertEqual(typicalDinnerCents([meal(priceCents: 300), meal(priceCents: 100), meal(priceCents: 200)]), 200)
        XCTAssertEqual(typicalDinnerCents([meal(priceCents: 100), meal(priceCents: 300)]), 200)
        XCTAssertEqual(typicalDinnerCents([]), 1)
    }

    func testReminderNamesTheDish() {
        let pair = SwapPair(original: meal("Chicken burrito bowl", proteinG: 30, timeMinutes: 20, priceCents: 400),
                            swap: meal("Black bean tacos", proteinG: 24, timeMinutes: 15, priceCents: 280))
        let r = dinnerReminder(on: day(3), pair: pair, calendar: calendar)
        XCTAssertEqual(r.title, "Thursday dinner: black bean tacos")
        XCTAssertEqual(r.body, "About 30% less than chicken burrito bowl, ready in 15 min. Estimated prices.")
        XCTAssertEqual(dinnerReminder(on: day(3), pair: nil, calendar: calendar).title, "Thursday dinner")
    }
}
