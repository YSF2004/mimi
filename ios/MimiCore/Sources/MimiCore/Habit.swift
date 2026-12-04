import Foundation

// The habit loop, kept honest: progress that resets each week instead of a streak you can lose,
// savings counted in something you can picture (dinners), and a reminder that names a real dish.

// MARK: This week's swaps

/// One flag per day of `date`'s week, in the calendar's own order (Sunday first in the US):
/// true when at least one swap was made that day. Starts fresh every week, so a missed day
/// never wipes out anything.
public func swapDays(_ ledger: SwapLedger, weekOf date: Date, calendar: Calendar = .current) -> [Bool] {
    guard let week = calendar.dateInterval(of: .weekOfYear, for: date) else { return Array(repeating: false, count: 7) }
    let days = Set(ledger.entries.map { calendar.startOfDay(for: $0.date) })
    return (0..<7).map { offset in
        guard let day = calendar.date(byAdding: .day, value: offset, to: week.start) else { return false }
        return days.contains(calendar.startOfDay(for: day))
    }
}

// MARK: Savings in dinners

/// What the person's swaps add up to, counted in dinners: every `dinnerCents` saved pays for one more.
public struct DinnerProgress: Hashable, Sendable {
    /// Whole dinners paid for so far.
    public let dinners: Int
    /// Saved toward the next one.
    public let towardNextCents: Int
    /// What one dinner costs here.
    public let dinnerCents: Int

    public var leftForNextCents: Int { dinnerCents - towardNextCents }
    /// 0...1, how full the next dinner is.
    public var fraction: Double { Double(towardNextCents) / Double(dinnerCents) }
}

public func dinnerProgress(savedCents: Int, dinnerCents: Int) -> DinnerProgress {
    let unit = max(dinnerCents, 1)
    let saved = max(savedCents, 0)
    return DinnerProgress(dinners: saved / unit, towardNextCents: saved % unit, dinnerCents: unit)
}

/// A typical Mimi dinner: the median price per serving across the menu. Fixed for a given menu,
/// so the count only ever moves because the person saved more.
public func typicalDinnerCents(_ meals: [Meal]) -> Int {
    let prices = meals.map(\.priceCentsPerServing).filter { $0 > 0 }.sorted()
    guard !prices.isEmpty else { return 1 }
    let mid = prices.count / 2
    return prices.count.isMultiple(of: 2) ? (prices[mid - 1] + prices[mid]) / 2 : prices[mid]
}

// MARK: The daily reminder

public struct DinnerReminder: Hashable, Sendable {
    public let title: String
    public let body: String
}

/// The reminder for `date`, naming that day's swap: "Thursday dinner: black bean tacos" /
/// "About 30% less than chicken burrito bowl, ready in 15 min. Estimated prices."
public func dinnerReminder(on date: Date, pair: SwapPair?, calendar: Calendar = .current) -> DinnerReminder {
    let weekday = calendar.weekdaySymbols[calendar.component(.weekday, from: date) - 1]
    guard let pair else {
        return DinnerReminder(title: "\(weekday) dinner", body: "Tonight’s swap is ready. See what it is and what it saves.")
    }
    let c = compareMeals(pair.original, pair.swap)
    let saving = c.priceSavingsPct > 0 ? "About \(c.priceSavingsPct)% less than \(pair.original.name.lowercased())" : "Instead of \(pair.original.name.lowercased())"
    return DinnerReminder(
        title: "\(weekday) dinner: \(pair.swap.name.lowercased())",
        body: "\(saving), ready in \(pair.swap.timeMinutes) min. Estimated prices."
    )
}
