import SwiftUI
import WidgetKit
import ActivityKit
import MimiCore

/// Today's dinner on the home screen and lock screen. It reads the person's goal, skips and
/// prices from the App Group snapshot the app writes, and picks the same dinner the app shows
/// today (`todaysPick`), refreshing at midnight. The shop in progress is a Live Activity, and
/// Control Center gets an "Open my list" control.
@main
struct MimiWidgets: WidgetBundle {
    var body: some Widget {
        TonightWidget()
        ShoppingLiveActivity()
        ListControl()
    }
}

/// The shop on the Lock Screen and in the Dynamic Island, from the first item ticked off until
/// it's all bought. The app starts and updates it (ShoppingTrip).
struct ShoppingLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ShoppingAttributes.self) { context in
            ShoppingActivityView(mealName: context.attributes.mealName, state: context.state)
                .activityBackgroundTint(Color.mimiSurfaceInverse)
                .activitySystemActionForegroundColor(Color.mimiOnDark)
                .widgetURL(ShoppingLink.url)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    TomatoMark(size: 28).padding(.leading, Space.xs)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    ShoppingCount(state: context.state).padding(.trailing, Space.xs)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.mealName)
                        .font(MimiFont.serif(15, relativeTo: .headline))
                        .foregroundStyle(Color.mimiOnDark)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: Space.sm) {
                        ShoppingBar(state: context.state)
                        ShoppingNext(state: context.state)
                    }
                    .padding(.horizontal, Space.xs)
                }
            } compactLeading: {
                TomatoMark(size: 20)
            } compactTrailing: {
                ShoppingCount(state: context.state, size: .compact)
            } minimal: {
                ShoppingCount(state: context.state, size: .minimal)
            }
            .widgetURL(ShoppingLink.url)
            .keylineTint(Color.mimiAccentFill)
        }
    }
}

struct TonightWidget: Widget {
    let kind = "TonightWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: TonightProvider()) { entry in
            TonightWidgetView(entry: entry)
        }
        .configurationDisplayName("Today’s pick")
        .description("Today’s meal and what it costs a serving.")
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
        let rotation = dailyRotation(pickableMeals(meals, preferences: snapshot.preferences, pantry: snapshot.pantry ?? Pantry()))
        return TonightEntry(date: date, meal: todaysPick(rotation, on: date, from: snapshot.firstDay))
    }
}
