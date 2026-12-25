import AppIntents
import SwiftUI
import MimiCore

// Siri, Shortcuts and Spotlight: "What’s today’s pick" and "Make my list", answered without opening
// the app. They run in the app's process and go through the same AppState calls as the buttons do.
// Siri wouldn't run an intent that opens the app by voice ("Sorry, I can't help with that", iOS 18.6
// simulator), so "Open my list" is for Control Center and the Shortcuts app, not a Siri phrase.
// iOS 27 Siri doesn't pass spoken "make … list" requests to Mimi either: it treats them as its own
// list requests and answers "Sorry, I can't help with that". So the card under today's pick has a
// Make my list button, which runs MakeListIntent without opening the app.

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
            view: PickSnippet(entry: entry, onList: AppState.shared.chosenMealId == meal.id)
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

/// Puts today’s pick on the list and says so. If a dinner is already on the list, it keeps that
/// list: a spoken request never throws away what's been ticked off.
struct MakeListIntent: AppIntent {
    static let title: LocalizedStringResource = "Make my list"
    static let description = IntentDescription("Puts today’s pick on your list.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let state = AppState.shared
        let hadList = state.chosenMealId != nil
        Self.makeTodaysList()
        guard let id = state.chosenMealId, let meal = state.meals.first(where: { $0.id == id }) else {
            return .result(dialog: "Open Mimi to see today’s pick.")
        }
        return .result(dialog: hadList ? "\(meal.name) is already on your list." : "\(meal.name) is on your list.")
    }

    /// Also run by the medium widget's "Make my list" link (mimi://make-list), which opens the app.
    @MainActor
    static func makeTodaysList() {
        let state = AppState.shared
        let router = Router.shared
        if state.chosenMealId != nil {
            router.open(.list)
        } else if let meal = state.pick(on: .now) {
            router.listMade(offerReminder: state.choose(meal.id))
        }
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
                // Not "Make my Mimi list": Siri hears that as a Reminders list called Mimi.
                "Make my list in \(.applicationName)",
                "Make today's list in \(.applicationName)",
            ],
            shortTitle: "Make my list",
            systemImageName: "cart"
        )
    }

    static let shortcutTileColor: ShortcutTileColor = .red
}

/// The card under Siri's answer: the dish, its photo, the price with its source month, and Make my
/// list (the card's one action, so it's tomato), or "On your list" once it's there.
struct PickSnippet: View {
    let entry: TonightEntry
    var onList = false

    var body: some View {
        HStack(spacing: Space.md) {
            if let meal = entry.meal {
                MealPhotoView(meal: meal, monogramSize: 28)
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            VStack(alignment: .leading, spacing: Space.sm) {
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
                .accessibilityElement(children: .combine)
                if entry.meal != nil {
                    if onList {
                        Label("On your list", systemImage: "checkmark")
                            .font(MimiFont.sans(13, .semibold, relativeTo: .footnote))
                            .foregroundStyle(.secondary)
                    } else {
                        // Runs in the background: the list is made without opening Mimi.
                        Button(intent: MakeListIntent()) {
                            Text("Make my list")
                                .font(MimiFont.sans(13, .semibold, relativeTo: .footnote))
                                .foregroundStyle(Color.mimiOnDark)
                                .padding(.horizontal, Space.md)
                                .frame(minHeight: 30)
                                .background(Color.mimiActionFill, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Space.lg)
    }
}
