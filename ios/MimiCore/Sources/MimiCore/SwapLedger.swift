import Foundation

/// One swap the person chose to make, with the per-serving saving at the time.
public struct LedgerEntry: Codable, Hashable, Sendable {
    public let date: Date
    public let originalId: String
    public let swapId: String
    public let savedCents: Int

    public init(date: Date, originalId: String, swapId: String, savedCents: Int) {
        self.date = date
        self.originalId = originalId
        self.swapId = swapId
        self.savedCents = savedCents
    }
}

public struct LedgerSummary: Hashable, Sendable {
    public let totalSavedCents: Int
    public let swapCount: Int
    /// Consecutive days, ending today or yesterday, with at least one swap.
    public let streakDays: Int
}

/// The running record of swaps made. Pure value type; the app persists the entries.
public struct SwapLedger: Codable, Hashable, Sendable {
    public private(set) var entries: [LedgerEntry]

    public init(entries: [LedgerEntry] = []) {
        self.entries = entries
    }

    /// Records a swap. Choosing the same swap twice on one day counts once, so
    /// tapping "Swap it" again never inflates the total.
    /// Takes back the swap recorded for this pair on this day, for "Undo swap".
    @discardableResult
    public mutating func remove(originalId: String, swapId: String, on date: Date, calendar: Calendar = .current) -> Bool {
        guard let index = entries.lastIndex(where: {
            $0.originalId == originalId && $0.swapId == swapId && calendar.isDate($0.date, inSameDayAs: date)
        }) else { return false }
        entries.remove(at: index)
        return true
    }

    @discardableResult
    public mutating func record(original: Meal, swap: Meal, on date: Date, calendar: Calendar = .current) -> Bool {
        let saved = compareMeals(original, swap).priceSavingsCents
        guard original.id != swap.id, saved > 0 else { return false }
        let duplicate = entries.contains {
            $0.originalId == original.id && $0.swapId == swap.id && calendar.isDate($0.date, inSameDayAs: date)
        }
        guard !duplicate else { return false }
        entries.append(LedgerEntry(date: date, originalId: original.id, swapId: swap.id, savedCents: saved))
        return true
    }

    public func summary(today: Date, calendar: Calendar = .current) -> LedgerSummary {
        let days = Set(entries.map { calendar.startOfDay(for: $0.date) })
        var streak = 0
        var day = calendar.startOfDay(for: today)
        if !days.contains(day), let yesterday = calendar.date(byAdding: .day, value: -1, to: day) {
            day = yesterday
        }
        while days.contains(day) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return LedgerSummary(
            totalSavedCents: entries.reduce(0) { $0 + $1.savedCents },
            swapCount: entries.count,
            streakDays: streak
        )
    }
}
