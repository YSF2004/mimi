import SwiftUI
import MimiCore

/// First-run setup (welcome, goal, foods to skip), also reused from Tonight to edit preferences.
struct OnboardingView: View {
    enum Mode { case firstRun, edit }

    let mode: Mode

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var step: Int
    @State private var goal: Goal
    @State private var skips: Set<FoodGroup>

    init(mode: Mode, initial: Preferences) {
        self.mode = mode
        _step = State(initialValue: mode == .firstRun ? 0 : 1)
        _goal = State(initialValue: initial.goal)
        _skips = State(initialValue: initial.skips)
    }

    private var firstStep: Int { mode == .firstRun ? 0 : 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.xxl) {
            topBar

            // Scrolls only when it has to (large text sizes), so no line is ever cut off. The welcome
            // sits on the button, so spare height goes to the photo, not a gap above Get started.
            GeometryReader { geo in
                ScrollView {
                    Group {
                        switch step {
                        case 0: welcome
                        case 1: goalStep
                        default: skipsStep
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(minHeight: step == 0 ? geo.size.height : nil, alignment: .bottomLeading)
                    .transition(.opacity)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicators(.hidden)
            }

            Button(primaryTitle) { advance() }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(.horizontal, Space.xl)
        .padding(.vertical, Space.lg)
        .background { backdrop }
        .sensoryFeedback(.selection, trigger: goal)
        .animation(Motion.settle, value: step)
    }

    // MARK: Steps

    private var topBar: some View {
        HStack {
            if step > firstStep {
                Button("Back") { step -= 1 }
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiOnDark.opacity(0.8))
                    .frame(minHeight: 44)
            } else if mode == .edit {
                Button("Cancel") { dismiss() }
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiOnDark.opacity(0.8))
                    .frame(minHeight: 44)
            }
            Spacer()
            // Not on the welcome photo: there only the yolk dot showed, like a stray mark.
            if mode == .firstRun && step > 0 {
                HStack(spacing: 6) {
                    ForEach(0..<3) { index in
                        Capsule()
                            .fill(index <= step ? Color.mimiHighlight : Color.mimiOnDark.opacity(0.25))
                            .frame(width: index == step ? 20 : 8, height: 8)
                    }
                }
                // As tall as the row, so the element isn't an 8pt strip.
                .frame(height: 44)
                .contentShape(Rectangle())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Step \(step + 1) of 3")
                .transition(.opacity)
            }
        }
        .frame(minHeight: 44)
    }

    /// Today's real pick: the same dish the feed will open on.
    private var showcase: Meal? {
        appState.pick(on: .now)
    }

    /// Show, don't tell: tonight's dish fills the welcome screen, then blurs behind the questions.
    @ViewBuilder private var backdrop: some View {
        ZStack {
            Color.mimiSurfaceInverse
            if mode == .firstRun, let meal = showcase {
                MealPhotoView(meal: meal, monogramSize: 80)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .blur(radius: step == 0 ? 0 : 22)
                    .overlay {
                        // On the welcome the dish stays bright: shade only under the clock and
                        // under the words. Behind the questions it dims to a warm blur.
                        LinearGradient(
                            stops: step == 0 ? [
                                .init(color: Color.mimiSurfaceInverse.opacity(0.35), location: 0),
                                .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0.16),
                                .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0.5),
                                .init(color: Color.mimiSurfaceInverse.opacity(0.9), location: 0.7),
                                .init(color: Color.mimiSurfaceInverse, location: 0.82),
                            ] : [
                                .init(color: Color.mimiSurfaceInverse.opacity(0.82), location: 0),
                                .init(color: Color.mimiSurfaceInverse.opacity(0.86), location: 0.22),
                                .init(color: Color.mimiSurfaceInverse.opacity(0.92), location: 0.44),
                                .init(color: Color.mimiSurfaceInverse, location: 0.6),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .animation(Motion.reveal, value: step)
                    .accessibilityHidden(true)
            }
        }
        .ignoresSafeArea()
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: Space.lg) {
            if mode == .firstRun, showcase != nil {
                // Room for the dish to show above the words.
                Spacer(minLength: 0).frame(height: 170)
            } else {
                TomatoMark(size: 104)
                    .padding(.leading, -Space.md)
            }
            Logo(size: 32, tone: .dark)
            // The photo says the rest: one line, then Get started. The pick itself explains
            // protein, prices and the list the first time it's on screen.
            Text("Good meals for\nunder $5 a serving.")
                .mimiText(.display)
                .foregroundStyle(Color.mimiOnDark)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var goalStep: some View {
        VStack(alignment: .leading, spacing: Space.lg) {
            Text("What matters most?")
                .mimiText(.title)
                .foregroundStyle(Color.mimiOnDark)
                .accessibilityAddTraits(.isHeader)
            Text("This decides which meals Mimi picks first.")
                .mimiText(.body)
                .foregroundStyle(Color.mimiOnDark.opacity(0.85))
            ForEach(Goal.allCases, id: \.self) { option in
                goalRow(option)
            }
        }
    }

    private func goalRow(_ option: Goal) -> some View {
        let isSelected = goal == option
        return Button {
            goal = option
        } label: {
            HStack(alignment: .top, spacing: Space.md) {
                Image(systemName: option.symbol)
                    .symbolSize(17, weight: .semibold)
                    .foregroundStyle(isSelected ? Color.mimiSurfaceInverse : Color.mimiOnDark)
                    .frame(width: 40, height: 40)
                    .background(isSelected ? Color.mimiHighlight : Color.mimiOnDark.opacity(0.1), in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.label)
                        .mimiText(.label)
                        .foregroundStyle(Color.mimiOnDark)
                    Text(option.detail)
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiOnDark.opacity(0.7))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .symbolSize(22)
                    .foregroundStyle(isSelected ? Color.mimiHighlight : Color.mimiOnDark.opacity(0.4))
            }
            .padding(Space.lg)
            .background(Color.mimiOnDark.opacity(isSelected ? 0.12 : 0.05), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(isSelected ? Color.mimiHighlight : Color.clear, lineWidth: 2)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(MimiPressStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var skipsStep: some View {
        VStack(alignment: .leading, spacing: Space.lg) {
            Text("Anything you’d rather skip?")
                .mimiText(.title)
                .foregroundStyle(Color.mimiOnDark)
                .accessibilityAddTraits(.isHeader)
            Text("Mimi won’t suggest meals with these. Eat everything? Skip ahead.")
                .mimiText(.body)
                .foregroundStyle(Color.mimiOnDark.opacity(0.85))

            Label {
                Text("Not an allergy filter. Always check labels.")
            } icon: {
                Image(systemName: "exclamationmark.triangle")
            }
            .mimiText(.bodySmall)
            .foregroundStyle(Color.mimiHighlight)

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: Space.md), GridItem(.flexible(), spacing: Space.md)],
                spacing: Space.md
            ) {
                ForEach(FoodGroup.allCases, id: \.self) { group in
                    skipTile(group)
                }
            }
            .sensoryFeedback(.selection, trigger: skips)

        }
    }

    /// A big food tile: tap to skip it (it fades, gets struck through and says "Skipping").
    private func skipTile(_ group: FoodGroup) -> some View {
        let skipped = skips.contains(group)
        return Button {
            withAnimation(Motion.settle) {
                if skipped { skips.remove(group) } else { skips.insert(group) }
            }
        } label: {
            VStack(alignment: .leading, spacing: Space.sm) {
                Text(group.emoji)
                    .symbolSize(32)
                    .frame(width: 56, height: 56)
                    .background(Color.mimiOnDark.opacity(skipped ? 0.05 : 0.12), in: Circle())
                    .grayscale(skipped ? 1 : 0)
                    .opacity(skipped ? 0.45 : 1)
                Text(group.label)
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiOnDark.opacity(skipped ? 0.6 : 1))
                    .strikethrough(skipped, color: Color.mimiHighlight)
                    .lineLimit(2, reservesSpace: true)
                Text(skipped ? "SKIPPING" : "ON THE MENU")
                    .mimiText(.eyebrow)
                    .foregroundStyle(skipped ? Color.mimiHighlight : Color.mimiOnDark.opacity(0.72))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Space.lg)
            .background(
                Color.mimiOnDark.opacity(skipped ? 0.1 : 0.05),
                in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(skipped ? Color.mimiHighlight : Color.mimiOnDark.opacity(0.12), lineWidth: skipped ? 2 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(MimiPressStyle())
        .accessibilityLabel(group.label)
        .accessibilityValue(skipped ? "Skipped" : "On the menu")
        .accessibilityHint("Double-tap to \(skipped ? "put it back on the menu" : "skip it")")
    }

    // MARK: Actions

    private var primaryTitle: String {
        switch step {
        case 0: return "Get started"
        case 1: return "Continue"
        default: return mode == .firstRun ? "Show me today’s pick" : "Save"
        }
    }

    private func advance() {
        guard step >= 2 else {
            step += 1
            return
        }
        appState.preferences = Preferences(goal: goal, skips: skips)
        if mode == .edit { dismiss() }
    }
}


private extension Goal {
    var symbol: String {
        switch self {
        case .budget: return "dollarsign"
        case .protein: return "bolt.fill"
        case .speed: return "timer"
        }
    }
}

private extension FoodGroup {
    var emoji: String {
        switch self {
        case .fishSeafood: return "🐟"
        case .redMeatPork: return "🥩"
        case .poultry: return "🍗"
        case .dairy: return "🧀"
        case .eggs: return "🥚"
        }
    }
}
