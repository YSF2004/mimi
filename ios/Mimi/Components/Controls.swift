import SwiftUI
import MimiCore

/// Card/Meal content: photo, name, protein and price. Callers wrap it in a NavigationLink.
struct MealCardContent: View {
    let meal: Meal

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            MealPhotoView(meal: meal)
                .frame(height: 112)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
                .overlay(alignment: .bottomLeading) {
                    Text(Format.money(meal.priceCentsPerServing))
                        .mimiText(.label)
                        .monospacedDigit()
                        .foregroundStyle(Color.mimiInk)
                        .padding(.horizontal, Space.sm)
                        .padding(.vertical, 2)
                        .background(Color.mimiSurface.opacity(0.95), in: Capsule())
                        .padding(Space.sm)
                }
            Text(meal.name)
                .mimiText(.label)
                .foregroundStyle(Color.mimiInk)
                .lineLimit(1)
            Text("\(Format.number(meal.proteinG))g protein · \(meal.timeMinutes) min")
                .mimiText(.bodySmall)
                .foregroundStyle(Color.mimiInkMuted)
                .lineLimit(1)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// Save heart laid over a meal photo: a 32pt circle inside a 44pt tap area.
struct SaveHeartButton: View {
    let mealName: String
    let isSaved: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isSaved ? "heart.fill" : "heart")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(isSaved ? Color.mimiAccent : Color.mimiInk)
                .frame(width: 32, height: 32)
                .background(Color.mimiSurface.opacity(0.95), in: Circle())
                .cardShadow()
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isSaved ? "Remove \(mealName) from saved" : "Save \(mealName)")
        .accessibilityAddTraits(isSaved ? .isSelected : [])
    }
}

/// Chip: pill filter toggle, at least 44pt tall.
struct ChipButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .mimiText(.label)
                .foregroundStyle(isSelected ? Color.mimiOnDark : Color.mimiInk)
                .padding(.horizontal, Space.lg)
                .frame(minHeight: 44)
                .background(isSelected ? Color.mimiAccent : Color.mimiSurface, in: Capsule())
                .overlay(Capsule().strokeBorder(isSelected ? Color.clear : Color.mimiLine))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct StatView: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .mimiText(.data)
                .foregroundStyle(Color.mimiInk)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(label)
                .mimiText(.bodySmall)
                .foregroundStyle(Color.mimiInkMuted)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// Servings stepper: 44pt buttons, and one adjustable element for VoiceOver.
struct ServingsStepper: View {
    @Binding var value: Int
    var range: ClosedRange<Int> = 1...8

    var body: some View {
        HStack(spacing: Space.xs) {
            stepButton("minus", enabled: value > range.lowerBound) { value -= 1 }
            Text("\(value)")
                .mimiText(.label)
                .monospacedDigit()
                .foregroundStyle(Color.mimiInk)
                .frame(minWidth: 20)
            stepButton("plus", enabled: value < range.upperBound) { value += 1 }
        }
        .padding(.horizontal, Space.xs)
        .background(Color.mimiSurface, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.mimiLine))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Servings")
        .accessibilityValue("\(value)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if value < range.upperBound { value += 1 }
            case .decrement: if value > range.lowerBound { value -= 1 }
            @unknown default: break
            }
        }
    }

    private func stepButton(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.mimiAccent)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
    }
}

/// Card/Insight: the "Mimi pick" callout, dark or mint.
struct InsightCard: View {
    enum Tone { case dark, mint }

    var tone: Tone = .dark
    let eyebrow: String
    let title: String
    var subtitle: String?
    var action: (() -> Void)?
    /// Show the chevron without an action, e.g. when a NavigationLink wraps the card.
    var showsChevron = false

    var body: some View {
        if let action {
            Button(action: action) { content(showsChevron: true) }
                .buttonStyle(.plain)
        } else {
            content(showsChevron: showsChevron)
        }
    }

    private func content(showsChevron: Bool) -> some View {
        HStack(spacing: Space.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(eyebrow)
                    .mimiText(.eyebrow)
                    .foregroundStyle(tone == .dark ? Color.mimiHighlight : Color.mimiAccent)
                Text(title)
                    .mimiText(.label)
                    .foregroundStyle(tone == .dark ? Color.mimiOnDark : Color.mimiInk)
                if let subtitle {
                    Text(subtitle)
                        .mimiText(.bodySmall)
                        .foregroundStyle(tone == .dark ? Color.mimiOnDark.opacity(0.75) : Color.mimiInkMuted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tone == .dark ? Color.mimiOnDark.opacity(0.7) : Color.mimiInkMuted)
            }
        }
        .padding(.horizontal, Space.lg)
        .padding(.vertical, 14)
        .frame(minHeight: 44)
        .background(tone == .dark ? Color.mimiSurfaceInverse : Color.mimiSurfaceAccent,
                    in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Row/Grocery: tap anywhere to check the item off.
struct GroceryRowView: View {
    let row: GroceryRow
    let isChecked: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: Space.md) {
                Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isChecked ? Color.mimiAccent : Color.mimiInkMuted)
                Text(row.name)
                    .mimiText(.body)
                    .strikethrough(isChecked)
                    .foregroundStyle(isChecked ? Color.mimiInkMuted : Color.mimiInk)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(Format.quantity(row.quantity, unit: row.unit))
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
                    .lineLimit(1)
                    .frame(width: 64, alignment: .trailing)
                Text(Format.money(row.priceCents))
                    .mimiText(.label)
                    .monospacedDigit()
                    .foregroundStyle(Color.mimiInk)
                    .frame(width: 60, alignment: .trailing)
            }
            .padding(.vertical, 11)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isChecked ? .isSelected : [])
        .accessibilityHint(isChecked ? "Marks as not bought" : "Marks as bought")
    }
}

/// Goal picker: three segments in a capsule track, each at least 44pt tall.
/// `.dark` sits on the Tonight screen; `.light` on cream pages.
struct GoalPicker: View {
    enum Tone { case dark, light }

    @Binding var goal: Goal
    var tone: Tone = .light

    var body: some View {
        HStack(spacing: Space.xs) {
            ForEach(Goal.allCases, id: \.self) { option in
                segment(option)
            }
        }
        .padding(Space.xs)
        .background(trackFill, in: Capsule())
        .overlay(Capsule().strokeBorder(trackStroke))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Goal")
    }

    private func segment(_ option: Goal) -> some View {
        let isSelected = option == goal
        return Button {
            withAnimation(.easeOut(duration: 0.2)) { goal = option }
        } label: {
            Text(option.label)
                .mimiText(.label)
                .foregroundStyle(isSelected ? selectedText : unselectedText)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(isSelected ? selectedFill : Color.clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.label)
        .accessibilityHint(option.summary)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var trackFill: Color { tone == .dark ? Color.mimiOnDark.opacity(0.1) : Color.mimiSurface }
    private var trackStroke: Color { tone == .dark ? Color.clear : Color.mimiLine }
    private var selectedFill: Color { tone == .dark ? .mimiHighlight : .mimiAccent }
    private var selectedText: Color { tone == .dark ? .mimiInk : .mimiOnDark }
    private var unselectedText: Color { tone == .dark ? Color.mimiOnDark.opacity(0.8) : .mimiInk }
}
