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

            // Scrolls only when it has to (large text sizes), so no line is ever cut off.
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
                .transition(.opacity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)

            Button(primaryTitle) { advance() }
                .buttonStyle(TonightButtonStyle(kind: .primary))
        }
        .padding(.horizontal, Space.xl)
        .padding(.vertical, Space.lg)
        .background { backdrop }
        .sensoryFeedback(.selection, trigger: goal)
        .animation(.easeOut(duration: 0.2), value: step)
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
            if mode == .firstRun {
                HStack(spacing: 6) {
                    ForEach(0..<3) { index in
                        Capsule()
                            .fill(index <= step ? Color.mimiHighlight : Color.mimiOnDark.opacity(0.25))
                            .frame(width: index == step ? 20 : 8, height: 8)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Step \(step + 1) of 3")
            }
        }
        .frame(minHeight: 44)
    }

    /// Tonight's real swap: the same dish the feed will open on.
    private var showcase: SwapPair? {
        tonightsPair(swapPairs(appState.meals), on: .now)
    }

    /// Show, don't tell: tonight's dish fills the welcome screen, then blurs behind the questions.
    @ViewBuilder private var backdrop: some View {
        ZStack {
            Color.mimiSurfaceInverse
            if mode == .firstRun, let pair = showcase {
                MealPhotoView(meal: pair.swap, monogramSize: 80)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .blur(radius: step == 0 ? 0 : 22)
                    .overlay {
                        LinearGradient(
                            stops: [
                                .init(color: Color.mimiSurfaceInverse.opacity(step == 0 ? 0.25 : 0.82), location: 0),
                                .init(color: Color.mimiSurfaceInverse.opacity(step == 0 ? 0.05 : 0.86), location: 0.22),
                                .init(color: Color.mimiSurfaceInverse.opacity(0.92), location: 0.44),
                                .init(color: Color.mimiSurfaceInverse, location: 0.6),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .animation(.easeInOut(duration: 0.45), value: step)
                    .accessibilityHidden(true)
            }
        }
        .ignoresSafeArea()
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: Space.lg) {
            if mode == .firstRun, let pair = showcase {
                // Room for the dish to show above the words.
                Spacer(minLength: 0).frame(height: 170)
                let c = compareMeals(pair.original, pair.swap)
                VStack(alignment: .leading, spacing: Space.sm) {
                    Text("TONIGHT, FOR EXAMPLE")
                        .mimiText(.receiptCaps)
                        .foregroundStyle(Color.mimiHighlight)
                    Text("\(pair.swap.name) instead of \(pair.original.name.lowercased())")
                        .font(.custom(MimiFont.serif, size: 17, relativeTo: .headline))
                        .foregroundStyle(Color.mimiOnDark)
                    HStack(spacing: 8) {
                        if c.priceSavingsCents > 0 {
                            welcomeChip("Save \(Format.money(c.priceSavingsCents))", fill: Color.mimiAccentFill)
                        }
                        welcomeChip("\(c.proteinRetainedPct >= 100 ? "More" : "\(c.proteinRetainedPct)%") protein", fill: Color.mimiOnDark.opacity(0.16))
                        welcomeChip("\(pair.swap.timeMinutes) min", fill: Color.mimiOnDark.opacity(0.16))
                    }
                }
                .accessibilityElement(children: .combine)
            } else {
                TomatoMark(size: 104)
                    .padding(.leading, -Space.md)
            }
            Logo(size: 32, tone: .dark)
            Text("Cheaper versions of\nthe dinners you crave.")
                .mimiText(.display)
                .foregroundStyle(Color.mimiOnDark)
                .accessibilityAddTraits(.isHeader)
            Text("Pick what you feel like eating. Mimi finds a cheaper dinner like it that keeps most of the protein, then makes your grocery list.")
                .mimiText(.body)
                .foregroundStyle(Color.mimiOnDark.opacity(0.8))
        }
    }

    private func welcomeChip(_ text: String, fill: Color) -> some View {
        Text(text)
            .font(.custom("BricolageGrotesque-SemiBold", size: 13, relativeTo: .footnote))
            .foregroundStyle(Color.mimiOnDark)
            .lineLimit(1)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(fill, in: Capsule())
    }

    private var goalStep: some View {
        VStack(alignment: .leading, spacing: Space.lg) {
            Text("What matters most?")
                .mimiText(.title)
                .foregroundStyle(Color.mimiOnDark)
                .accessibilityAddTraits(.isHeader)
            Text("Every swap keeps at least 70% of the protein and costs less. This decides which one wins.")
                .mimiText(.body)
                .foregroundStyle(Color.mimiOnDark.opacity(0.75))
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
                    .font(.system(size: 17, weight: .semibold))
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
                    .font(.system(size: 22))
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
            Text("Mimi won’t suggest meals with these. Skip this if you eat everything.")
                .mimiText(.body)
                .foregroundStyle(Color.mimiOnDark.opacity(0.75))

            Label {
                Text("This hides meals by ingredient. It isn’t an allergy filter, so always check labels.")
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
            withAnimation(.snappy) {
                if skipped { skips.remove(group) } else { skips.insert(group) }
            }
        } label: {
            VStack(alignment: .leading, spacing: Space.sm) {
                Text(group.emoji)
                    .font(.system(size: 32))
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
                    .mimiText(.receiptCaps)
                    .foregroundStyle(skipped ? Color.mimiHighlight : Color.mimiOnDark.opacity(0.5))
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
        default: return mode == .firstRun ? "Show me tonight’s swap" : "Save"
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
