import SwiftUI
import WidgetKit
import MimiCore

/// Tonight's swap on the home screen and lock screen. It reads the person's goal, skips and
/// prices from the App Group snapshot the app writes, and picks the same swap the app shows
/// today (`tonightsPair`), refreshing at midnight.
@main
struct MimiWidgets: WidgetBundle {
    var body: some Widget {
        TonightWidget()
    }
}

struct TonightWidget: Widget {
    let kind = "TonightWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TonightProvider()) { entry in
            TonightWidgetView(entry: entry)
        }
        .configurationDisplayName("Today’s swap")
        .description("Today’s swap and how much it saves.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct TonightProvider: TimelineProvider {
    func placeholder(in context: Context) -> TonightEntry {
        entry(on: .now, snapshot: .empty)
    }

    func getSnapshot(in context: Context, completion: @escaping (TonightEntry) -> Void) {
        completion(entry(on: .now, snapshot: SharedStore.read()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TonightEntry>) -> Void) {
        let snapshot = SharedStore.read()
        let calendar = Calendar.current
        let today = entry(on: .now, snapshot: snapshot)
        let midnight = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: .now) ?? .now)
        let tomorrow = entry(on: midnight, snapshot: snapshot)
        completion(Timeline(entries: [today, tomorrow], policy: .after(midnight)))
    }

    private func entry(on date: Date, snapshot: WidgetSnapshot) -> TonightEntry {
        let meals = applyingUserPrices(applyingRegion(Fixtures.meals, snapshot.priceRegion), snapshot.userPrices)
        let rotation = dailyRotation(swapPairs(meals, preferences: snapshot.preferences, pantry: snapshot.pantry ?? Pantry()))
        let pair = tonightsPair(rotation, on: date, from: snapshot.firstDay)
        let comparison = pair.map { compareMeals($0.original, $0.swap) }
        return TonightEntry(
            date: date,
            original: pair?.original,
            swap: pair?.swap,
            savedCents: comparison?.priceSavingsCents ?? 0,
            savedPct: comparison?.priceSavingsPct ?? 0,
            proteinKeptPct: comparison?.proteinRetainedPct ?? 0,
            savedThisMonthCents: snapshot.savedThisMonthCents
        )
    }
}
