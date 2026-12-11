import SwiftUI
import WidgetKit
import MimiCore

// The widget's entry and view. Compiled into the app as well, so a debug build can show every
// widget size in a gallery (-mimiWidgets YES) for design reviews.

struct TonightEntry: TimelineEntry {
    let date: Date
    /// Today's dinner, nil before Mimi has one to show.
    let meal: Meal?

    /// "$2.41 a serving · est. Dec 2026": the price with "est." and its month, since the widget has
    /// no room for the full source line, and must never look like a live price.
    var priceLine: String? {
        guard let meal else { return nil }
        return "\(Format.money(meal.priceCentsPerServing)) a serving · est. \(month)"
    }

    /// The lock screen's one short line: "$2.41 · est. Dec 2026".
    var shortPriceLine: String? {
        guard let meal else { return nil }
        return "\(Format.money(meal.priceCentsPerServing)) · est. \(month)"
    }

    private var month: String {
        meal.map { priceSourceLine(meals: [$0]).components(separatedBy: ", ").last ?? "" } ?? ""
    }
}

struct TonightWidgetView: View {
    let entry: TonightEntry
    /// Set only by the app's debug widget gallery, which has no widget family of its own.
    var familyOverride: WidgetFamily?
    @Environment(\.widgetFamily) private var environmentFamily
    private var family: WidgetFamily { familyOverride ?? environmentFamily }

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

    /// The small widget's photo with a dark fade for the words, shared with the debug gallery.
    static func smallBackground(_ entry: TonightEntry) -> some View {
        ZStack {
            if let meal = entry.meal {
                MealPhotoView(meal: meal, monogramSize: 40)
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

    private var small: some View {
        VStack(alignment: .leading, spacing: 2) {
            Spacer(minLength: 0)
            Text("TODAY")
                .mimiText(.receiptCaps)
                .foregroundStyle(Color.mimiHighlight)
            Text(entry.meal?.name ?? "Open mimi")
                .font(MimiFont.serif(17, relativeTo: .headline))
                .foregroundStyle(Color.mimiOnDark)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            if let price = entry.priceLine {
                Text(price)
                    .font(MimiFont.sans(11, .semibold, relativeTo: .caption))
                    .foregroundStyle(Color.mimiOnDark)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
        }
        .accessibilityElement(children: .combine)
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(for: .widget) { Self.smallBackground(entry) }
    }

    private var medium: some View {
        HStack(spacing: Space.md) {
            if let meal = entry.meal {
                MealPhotoView(meal: meal, monogramSize: 36)
                    .frame(width: 120)
                    .frame(maxHeight: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Logo(size: 18, tone: .dark)
                    Spacer(minLength: 0)
                    Text("TODAY")
                        .mimiText(.receiptCaps)
                        .foregroundStyle(Color.mimiHighlight)
                }
                Spacer(minLength: 0)
                Text(entry.meal?.name ?? "Open Mimi for today’s pick")
                    .font(MimiFont.serif(19, relativeTo: .headline))
                    .foregroundStyle(Color.mimiOnDark)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .widgetAccentable()
                if let price = entry.priceLine {
                    Text(price)
                        .font(MimiFont.sans(11, .semibold, relativeTo: .caption))
                        .foregroundStyle(Color.mimiHighlight)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                if entry.meal != nil {
                    // Opens the app with today's pick on the list (or the list it already has).
                    Link(destination: URL(string: "mimi://make-list")!) {
                        Text("Make my list")
                            .font(MimiFont.sans(13, .semibold, relativeTo: .footnote))
                            .foregroundStyle(Color.mimiOnDark)
                            .padding(.horizontal, Space.md)
                            .frame(minHeight: 30)
                            .background(Color.mimiActionFill, in: Capsule())
                    }
                    .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .containerBackground(Color.mimiSurfaceInverse, for: .widget)
    }

    // MARK: Lock screen

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("mimi · today")
                .font(.headline)
                .widgetAccentable()
            Text(entry.meal?.name ?? "Open mimi")
                .font(.body)
                .lineLimit(1)
            if let price = entry.shortPriceLine {
                Text(price)
                    .font(.caption)
                    .lineLimit(1)
            }
        }
        .containerBackground(for: .widget) { Color.clear }
    }

    private var inline: some View {
        Text(entry.meal.map { "Today: \($0.name)" } ?? "mimi")
            .containerBackground(for: .widget) { Color.clear }
    }
}
