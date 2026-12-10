import AppIntents
import SwiftUI
import MimiCore

// Siri, Shortcuts and Spotlight: three things Mimi does without a tap. "What’s today’s pick",
// "Make my list" and "Open my list". They run in the app and go through the same AppState and
// Router calls as the buttons do.

/// Says today’s dinner and its estimated price a serving, with a small card.
struct TodaysPickIntent: AppIntent {
    static let title: LocalizedStringResource = "Today’s pick"
    static let description = IntentDescription("Says today’s dinner and its estimated price a serving.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        let entry = TonightEntry(date: .now, meal: AppState.shared.pick(on: .now))
        guard let meal = entry.meal else {
            return .result(dialog: "Open Mimi to see today’s pick.", view: PickSnippet(entry: entry))
        }
        let price = Format.money(meal.priceCentsPerServing)
        return .result(
            dialog: "Today’s pick is \(meal.name). \(price) a serving, \(Self.spokenSource(meal)).",
            view: PickSnippet(entry: entry)
        )
    }

    /// The price source, said aloud: "estimated for Dec 2026", never as if the price were live.
    static func spokenSource(_ meal: Meal) -> String {
        let line = priceSourceLine(meals: [meal])
        let month = line.components(separatedBy: ", ").last ?? ""
        if line == "Your prices" { return "at your prices" }
        if line.hasPrefix("Your") { return "from your prices and estimates for \(month)" }
        return "estimated for \(month)"
    }
}

/// Puts today’s pick on the list and opens it. If a dinner is already on the list, it just opens
/// that list: a spoken request never throws away what's been ticked off.
struct MakeListIntent: AppIntent {
    static let title: LocalizedStringResource = "Make my list"
    static let description = IntentDescription("Puts today’s pick on your list and opens it.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        let state = AppState.shared
        let router = Router.shared
        if state.chosenMealId != nil {
            router.open(.list)
        } else if let meal = state.pick(on: .now) {
            router.listMade(offerReminder: state.choose(meal.id))
        }
        return .result()
    }
}

/// Opens the List tab.
struct OpenListIntent: AppIntent {
    static let title: LocalizedStringResource = "Open my list"
    static let description = IntentDescription("Opens your grocery list.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        Router.shared.show(.list)
        return .result()
    }
}

struct MimiShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: TodaysPickIntent(),
            phrases: [
                "What's today's pick in \(.applicationName)",
                "What's for dinner in \(.applicationName)",
                "\(.applicationName) today's pick",
            ],
            shortTitle: "Today’s pick",
            systemImageName: "fork.knife"
        )
        AppShortcut(
            intent: MakeListIntent(),
            phrases: [
                "Make my \(.applicationName) list",
                "Make my list in \(.applicationName)",
            ],
            shortTitle: "Make my list",
            systemImageName: "cart"
        )
        AppShortcut(
            intent: OpenListIntent(),
            phrases: [
                "Open my \(.applicationName) list",
                "Show my \(.applicationName) list",
            ],
            shortTitle: "Open my list",
            systemImageName: "list.bullet"
        )
    }

    static let shortcutTileColor: ShortcutTileColor = .red
}

/// The card under Siri's answer: the dish, its photo, and the price with its source month.
struct PickSnippet: View {
    let entry: TonightEntry

    var body: some View {
        HStack(spacing: Space.md) {
            if let meal = entry.meal {
                MealPhotoView(meal: meal, monogramSize: 28)
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Today’s pick")
                    .font(MimiFont.sans(13, .semibold, relativeTo: .footnote))
                    .foregroundStyle(.secondary)
                Text(entry.meal?.name ?? "Open Mimi")
                    .font(MimiFont.serif(19, relativeTo: .headline))
                    .lineLimit(2)
                if let price = entry.priceLine {
                    Text(price)
                        .font(MimiFont.sans(13, relativeTo: .footnote))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Space.lg)
        .accessibilityElement(children: .combine)
    }
}
