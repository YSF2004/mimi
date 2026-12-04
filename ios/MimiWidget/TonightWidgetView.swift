import SwiftUI
import WidgetKit
import MimiCore

// The widget's entry and view. Compiled into the app as well, so a debug build can show every
// widget size in a gallery (-mimiWidgets YES) for design reviews.

struct TonightEntry: TimelineEntry {
    let date: Date
    let original: Meal?
    let swap: Meal?
    let savedCents: Int
    let savedPct: Int
    let proteinKeptPct: Int
    let savedThisMonthCents: Int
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
        .containerBackground(for: .widget) { Self.smallBackground(entry) }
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
                    // The short label, so the date is never cut off on the medium widget.
                    Text(shortPriceSourceLabel([original, swap]))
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
