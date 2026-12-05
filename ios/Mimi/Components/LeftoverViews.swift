import SwiftUI
import MimiCore

/// Dinners that use up what the list's whole packs leave behind, each one a tap from this week's plan.
struct LeftoverSection: View {
    @Environment(AppState.self) private var appState
    let dinners: [LeftoverDinner]
    /// Adds the dinner to this week (and, on today's list, today's dinner with it).
    let onAdd: (Meal) -> Void
    /// Shown once something's added from today's list, to jump to the combined week list.
    var onSeeWeek: (() -> Void)?

    var body: some View {
        if !dinners.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Text("Use what’s left")
                    .mimiText(.heading)
                    .foregroundStyle(Color.mimiInk)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, Space.lg)
                    .padding(.bottom, Space.xs)

                ForEach(Array(dinners.enumerated()), id: \.element.id) { index, dinner in
                    if index > 0 { Divider().overlay(Color.mimiLine) }
                    row(dinner)
                }

                if let onSeeWeek, dinners.contains(where: { appState.weekPlan.contains($0.meal.id) }) {
                    Button(action: onSeeWeek) {
                        Text("See this week’s list")
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiOnDark)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Color.mimiSurfaceInverse, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(MimiPressStyle())
                    .padding(.vertical, Space.md)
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
                    MealPhotoView(meal: dinner.meal, monogramSize: 20)
                        .frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        // The name is read from the text beside it.
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(dinner.meal.name)
                            .mimiText(.body)
                            .foregroundStyle(Color.mimiInk)
                            .lineLimit(2)
                        (Text("Uses your \(usesText(dinner.uses)) · ") + Text(Format.money(dinner.usedCents)).foregroundStyle(Color.mimiSavings))
                            .mimiText(.bodySmall)
                            .foregroundStyle(Color.mimiInkMuted)
                            .lineLimit(2)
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
                Text(added ? "Added" : "Add")
                    .mimiText(.label)
                    .foregroundStyle(added ? Color.mimiAccent : Color.mimiOnDark)
                    .padding(.horizontal, Space.lg)
                    .frame(minWidth: 72, minHeight: 44)
                    .background(added ? Color.clear : Color.mimiActionFill, in: Capsule())
                    .overlay(Capsule().strokeBorder(added ? Color.mimiAccent : Color.clear, lineWidth: 1.5))
            }
            .buttonStyle(MimiPressStyle())
            .disabled(added || full)
            .opacity(full ? 0.4 : 1)
            .sensoryFeedback(.success, trigger: added)
            .accessibilityLabel(added ? "\(dinner.meal.name) is in this week" : full ? "This week is full" : "Add \(dinner.meal.name) to this week")
        }
        .padding(.vertical, Space.md)
    }

    /// "chicken breast, onion and rice"; past three, "chicken breast, onion and 2 more".
    private func usesText(_ names: [String]) -> String {
        guard names.count > 3 else { return leftoverPhrase(names) }
        return names.prefix(2).map { $0.lowercased() }.joined(separator: ", ") + " and \(names.count - 2) more"
    }
}
