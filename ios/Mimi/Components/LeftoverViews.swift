import SwiftUI
import MimiCore

/// Dinners that use up what the list's whole packs leave behind, each one a tap from this week's plan.
struct LeftoverSection: View {
    @Environment(AppState.self) private var appState
    let dinners: [LeftoverDinner]
    let leftoverCents: Int
    /// Adds the dinner to this week (and, on today's list, today's dinner with it).
    let onAdd: (Meal) -> Void
    /// Shown once something's added from today's list, to jump to the combined week list.
    var onSeeWeek: (() -> Void)?

    var body: some View {
        if !dinners.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Text("USE WHAT’S LEFT")
                    .mimiText(.eyebrow)
                    .foregroundStyle(Color.mimiInk)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, Space.md)
                Text("Whole packs leave about \(Format.approxMoney(leftoverCents)) over. \(dinners.count == 1 ? "This dinner uses" : "These dinners use") some of it up.")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
                    .padding(.bottom, Space.sm)

                ForEach(Array(dinners.enumerated()), id: \.element.id) { index, dinner in
                    if index > 0 { Divider().overlay(Color.mimiLine) }
                    row(dinner)
                }

                if let onSeeWeek, dinners.contains(where: { appState.weekPlan.contains($0.meal.id) }) {
                    Divider().overlay(Color.mimiLine)
                    Button(action: onSeeWeek) {
                        Label { Text("See this week’s list") } icon: { MiIcon(.weekAdded, size: 16, relativeTo: .subheadline) }
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiAction)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .transition(.opacity)
                }
            }
            .padding(.horizontal, Space.lg)
            .padding(.bottom, Space.xs)
            .background(Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color.mimiLine))
        }
    }

    private func row(_ dinner: LeftoverDinner) -> some View {
        let added = appState.weekPlan.contains(dinner.meal.id)
        let full = appState.weekPlan.isFull && !added

        return HStack(spacing: Space.md) {
            NavigationLink(value: MealRoute(mealId: dinner.meal.id)) {
                HStack(spacing: Space.md) {
                    MealPhotoView(meal: dinner.meal, monogramSize: 18)
                        .frame(width: 56, height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        // The name is read from the text beside it.
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(dinner.meal.name)
                            .mimiText(.body)
                            .foregroundStyle(Color.mimiInk)
                            .lineLimit(2)
                        Text("Uses your \(usesText(dinner.uses))")
                            .mimiText(.bodySmall)
                            .foregroundStyle(Color.mimiInkMuted)
                            .lineLimit(2)
                        Text("\(Format.money(dinner.usedCents)) of what’s left")
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiSavings)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens the recipe")

            Button {
                withAnimation(.snappy) { onAdd(dinner.meal) }
            } label: {
                MiIcon(added ? .weekAdded : .weekAdd, size: 22, relativeTo: .title3)
                    .foregroundStyle(added ? Color.mimiAccent : (full ? Color.mimiInkMuted : Color.mimiAction))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(MimiPressStyle())
            .disabled(added || full)
            .sensoryFeedback(.success, trigger: added)
            .accessibilityLabel(added ? "\(dinner.meal.name) is in this week" : full ? "This week is full" : "Add \(dinner.meal.name) to this week")
        }
        .padding(.vertical, Space.sm)
    }

    /// "chicken breast, onion and rice"; past three, "chicken breast, onion and 2 more".
    private func usesText(_ names: [String]) -> String {
        guard names.count > 3 else { return leftoverPhrase(names) }
        return names.prefix(2).map { $0.lowercased() }.joined(separator: ", ") + " and \(names.count - 2) more"
    }
}
