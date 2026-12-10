import SwiftUI
import AppIntents

// What the shop looks like on the Lock Screen and in the Dynamic Island. Compiled into the app
// as well, so a debug build can show every state in a gallery (-mimiActivity YES).
//
// One job: the next thing to pick up, with a button to tick it off. Espresso like the pick's page;
// tomato only on that button. No prices here: the list has them, with their source.

enum ShoppingLink {
    /// Tapping the activity opens the list.
    static let url = URL(string: "mimi://list")
}

/// The Lock Screen banner.
struct ShoppingActivityView: View {
    let mealName: String
    let state: ShoppingAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: Space.md) {
            HStack(spacing: Space.sm) {
                TomatoMark(size: 24)
                Text(mealName)
                    .font(MimiFont.serif(17, relativeTo: .headline))
                    .foregroundStyle(Color.mimiOnDark)
                    .lineLimit(1)
                Spacer(minLength: Space.sm)
                ShoppingCount(state: state)
            }
            ShoppingBar(state: state)
            ShoppingNext(state: state)
        }
        .padding(Space.lg)
    }
}

/// "3 of 8 left", or a short form for the Dynamic Island's small spaces.
struct ShoppingCount: View {
    enum Size { case full, compact, minimal }

    let state: ShoppingAttributes.ContentState
    var size: Size = .full

    var body: some View {
        Group {
            if state.isDone {
                Image(systemName: "checkmark")
                    .font(.system(size: size == .full ? 15 : 13, weight: .bold))
                    .accessibilityLabel("All bought")
            } else {
                switch size {
                case .full: Text("\(state.left) of \(state.total) left")
                case .compact: Text("\(state.left) left")
                case .minimal: Text("\(state.left)")
                }
            }
        }
        .font(MimiFont.sans(size == .full ? 15 : 14, .semibold, relativeTo: .subheadline))
        .monospacedDigit()
        .foregroundStyle(Color.mimiHighlight)
        .contentTransition(.numericText(countsDown: true))
        .lineLimit(1)
    }
}

/// How much is in the basket.
struct ShoppingBar: View {
    let state: ShoppingAttributes.ContentState

    var body: some View {
        GeometryReader { proxy in
            Capsule()
                .fill(Color.mimiOnDark.opacity(0.16))
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Color.mimiHighlight)
                        .frame(width: max(6, proxy.size.width * Double(state.bought) / Double(max(state.total, 1))))
                }
        }
        .frame(height: 6)
        .accessibilityElement()
        .accessibilityLabel("Items left")
        .accessibilityValue(state.isDone ? "All bought" : "\(state.left) of \(state.total)")
    }
}

/// The next thing to pick up, with the one button; or, once it's all bought, the next step.
struct ShoppingNext: View {
    let state: ShoppingAttributes.ContentState

    var body: some View {
        if let id = state.nextRowId, let name = state.nextName {
            HStack(spacing: Space.md) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(["Next", state.nextAisle].compactMap { $0 }.joined(separator: " · "))
                        .mimiText(.receiptCaps)
                        .foregroundStyle(Color.mimiOnDark.opacity(0.65))
                    Text(name)
                        .font(MimiFont.sans(17, .semibold, relativeTo: .body))
                        .foregroundStyle(Color.mimiOnDark)
                        .lineLimit(1)
                    if let amount = state.nextAmount {
                        Text(amount)
                            .font(MimiFont.sans(13, relativeTo: .footnote))
                            .foregroundStyle(Color.mimiOnDark.opacity(0.75))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)

                Button(intent: GotItIntent(rowId: id)) {
                    Label("Got it", systemImage: "checkmark")
                        .font(MimiFont.sans(15, .semibold, relativeTo: .subheadline))
                        .foregroundStyle(Color.mimiOnDark)
                        .padding(.horizontal, Space.lg)
                        .frame(minHeight: 44)
                        .background(Capsule().fill(Color.mimiActionFill))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Got it: \(name)")
                .accessibilityInputLabels(["Got it", "Got \(name)"] as [String])
            }
            .id(id)
            .transition(.push(from: .bottom))
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text("All bought")
                    .font(MimiFont.sans(17, .semibold, relativeTo: .body))
                    .foregroundStyle(Color.mimiOnDark)
                Text("Time to cook.")
                    .font(MimiFont.sans(13, relativeTo: .footnote))
                    .foregroundStyle(Color.mimiOnDark.opacity(0.75))
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }
}
