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

            Group {
                switch step {
                case 0: welcome
                case 1: goalStep
                default: skipsStep
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .transition(.opacity)

            Spacer(minLength: 0)

            Button(primaryTitle) { advance() }
                .buttonStyle(TonightButtonStyle(kind: .primary))
        }
        .padding(.horizontal, Space.xl)
        .padding(.vertical, Space.lg)
        .background(Color.mimiSurfaceInverse.ignoresSafeArea())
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

    private var welcome: some View {
        VStack(alignment: .leading, spacing: Space.xl) {
            TomatoMark(size: 104)
                .padding(.leading, -Space.md)
            Logo(size: 44, tone: .dark)
            Text("Same craving,\na smarter version.")
                .mimiText(.display)
                .foregroundStyle(Color.mimiOnDark)
                .accessibilityAddTraits(.isHeader)
            Text("Pick what you feel like eating. Mimi finds a cheaper version that keeps the protein, shows you the math, and writes your grocery list.")
                .mimiText(.body)
                .foregroundStyle(Color.mimiOnDark.opacity(0.8))
        }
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

            FlowLayout(spacing: Space.sm) {
                ForEach(FoodGroup.allCases, id: \.self) { group in
                    ChipButton(title: group.label, isSelected: skips.contains(group)) {
                        if skips.contains(group) {
                            skips.remove(group)
                        } else {
                            skips.insert(group)
                        }
                    }
                }
            }

            Label {
                Text("This hides meals by ingredient. It isn’t an allergy filter, so always check labels.")
            } icon: {
                Image(systemName: "exclamationmark.triangle")
            }
            .mimiText(.bodySmall)
            .foregroundStyle(Color.mimiOnDark.opacity(0.7))
        }
    }

    // MARK: Actions

    private var primaryTitle: String {
        switch step {
        case 0: return "Get started"
        case 1: return "Continue"
        default: return mode == .firstRun ? "Show tonight’s swap" : "Save"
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

/// Wraps chips onto as many lines as they need.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(rows.count - 1, 0))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = rows[rows.count - 1].indices.isEmpty ? size.width : rows[rows.count - 1].width + spacing + size.width
            if needed > width, !rows[rows.count - 1].indices.isEmpty {
                rows.append(Row())
            }
            var row = rows[rows.count - 1]
            row.width = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            row.height = max(row.height, size.height)
            row.indices.append(index)
            rows[rows.count - 1] = row
        }
        return rows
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
