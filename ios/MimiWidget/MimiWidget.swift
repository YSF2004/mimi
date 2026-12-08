import SwiftUI
import WidgetKit
import MimiCore

/// Today's dinner on the home screen and lock screen. It reads the person's goal, skips and
/// prices from the App Group snapshot the app writes, and picks the same dinner the app shows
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
        .configurationDisplayName("Today’s dinner")
        .description("Today’s dinner and what it costs a serving.")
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
        return TonightEntry(date: date, meal: tonightsPair(rotation, on: date, from: snapshot.firstDay)?.swap)
    }
}
