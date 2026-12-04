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
        .configurationDisplayName("Tonight’s swap")
        .description("Tonight’s swap and how much it saves.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

struct TonightEntry: TimelineEntry {
    let date: Date
    let original: Meal?
    let swap: Meal?
    let savedCents: Int
    let savedPct: Int
    let proteinKeptPct: Int
    let savedThisMonthCents: Int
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
        let meals = applyingUserPrices(Fixtures.meals, snapshot.userPrices)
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

struct TonightWidgetView: View {
    let entry: TonightEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            switch family {
            case .systemMedium: medium
            case .accessoryRectangular: rectangular
            case .accessoryInline: inline
            default: small
            }
        }
        .widgetURL(URL(string: "mimi://tonight"))
    }

    // MARK: Home screen

    private var small: some View {
        VStack(alignment: .leading, spacing: 2) {
            Spacer(minLength: 0)
            Text("TONIGHT")
                .mimiText(.receiptCaps)
                .foregroundStyle(Color.mimiHighlight)
            Text(entry.swap?.name ?? "Open mimi")
                .font(.custom(MimiFont.chunky, size: 17, relativeTo: .headline))
                .foregroundStyle(Color.mimiOnDark)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            if entry.savedCents > 0 {
                // A percentage and "est.": the widget has no room for the source, and must never look like a live price.
                Text("\(entry.savedPct)% less · est.")
                    .font(.custom("IBMPlexMono-SemiBold", size: 12, relativeTo: .caption))
                    .foregroundStyle(Color.mimiOnDark)
            }
        }
        .accessibilityElement(children: .combine)
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(for: .widget) {
            ZStack {
                if let swap = entry.swap {
                    MealPhotoView(meal: swap, monogramSize: 40)
                } else {
                    Color.mimiSurfaceInverse
                }
                LinearGradient(
                    stops: [
                        .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0.25),
                        .init(color: Color.mimiSurfaceInverse.opacity(0.9), location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
    }

    private var medium: some View {
        HStack(spacing: Space.md) {
            if let swap = entry.swap {
                MealPhotoView(meal: swap, monogramSize: 36)
                    .frame(width: 120)
                    .frame(maxHeight: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            VStack(alignment: .leading, spacing: 4) {
                Logo(size: 18, tone: .dark)
                Spacer(minLength: 0)
                if let original = entry.original {
                    Text("Craving \(original.craving.phrase)?")
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiOnDark.opacity(0.75))
                        .lineLimit(1)
                }
                Text(entry.swap?.name ?? "Open Mimi for tonight’s swap")
                    .font(.custom(MimiFont.chunky, size: 19, relativeTo: .headline))
                    .foregroundStyle(Color.mimiOnDark)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                if entry.savedCents > 0 {
                    Text("Keep \(entry.proteinKeptPct)% protein · \(entry.savedPct)% less")
                        .font(.custom("IBMPlexMono-SemiBold", size: 11, relativeTo: .caption))
                        .foregroundStyle(Color.mimiHighlight)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                if let original = entry.original, let swap = entry.swap {
                    Text(compactPriceSourceLabel([original, swap]))
                        .font(.custom("IBMPlexMono-Medium", size: 10, relativeTo: .caption2))
                        .foregroundStyle(Color.mimiOnDark.opacity(0.72))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .containerBackground(Color.mimiSurfaceInverse, for: .widget)
    }

    // MARK: Lock screen

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("mimi · tonight")
                .font(.headline)
                .widgetAccentable()
            Text(entry.swap?.name ?? "Open mimi")
                .font(.body)
                .lineLimit(1)
            if entry.savedThisMonthCents > 0 {
                Text("Saved \(Format.money(entry.savedThisMonthCents)) this month")
                    .font(.caption)
                    .lineLimit(1)
            } else if entry.savedCents > 0 {
                Text("Save about \(Format.approxMoney(entry.savedCents)) tonight")
                    .font(.caption)
                    .lineLimit(1)
            }
        }
        .containerBackground(for: .widget) { Color.clear }
    }

    private var inline: some View {
        Text(entry.swap.map { "Tonight: \($0.name)" } ?? "mimi")
            .containerBackground(for: .widget) { Color.clear }
    }
}
