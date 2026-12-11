import SwiftUI
import MimiCore

/// The bottom of a list: what's already at home. Tap a row to put it back on the list;
/// "Always" keeps it in the pantry for every future list.
struct AtHomeSection: View {
    @Environment(AppState.self) private var appState
    let rows: [GroceryRow]
    /// Rows marked at home for this list only (the rest come from the pantry).
    let marked: Set<String>
    let onRestore: (GroceryRow) -> Void

    var body: some View {
        if !rows.isEmpty {
            VStack(spacing: 0) {
                let worth = Format.money(rows.reduce(0) { $0 + $1.priceCents })
                HStack {
                    Text("Already at home")
                        .mimiText(.heading)
                        .foregroundStyle(Color.mimiInkMuted)
                    Spacer()
                    Text(worth)
                        .mimiText(.label)
                        .foregroundStyle(Color.mimiInkMuted)
                }
                .padding(.top, Space.md)
                .padding(.bottom, Space.xs)
                // One heading that says what the number is, not a bare price on its own.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Already at home, \(worth) worth")
                .accessibilityAddTraits(.isHeader)

                ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                    if index > 0 { Divider().overlay(Color.mimiLine) }
                    let always = appState.pantry.has(row.name)
                    HStack(spacing: Space.md) {
                        Button {
                            onRestore(row)
                        } label: {
                            HStack {
                                Text(row.name)
                                    .mimiText(.body)
                                    .foregroundStyle(Color.mimiInkMuted)
                                    .lineLimit(1)
                                Spacer()
                                Text(Format.quantity(row.quantity, unit: row.unit))
                                    .mimiText(.bodySmall)
                                    .foregroundStyle(Color.mimiInkMuted)
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Puts it back on the list")

                        Button {
                            withAnimation(Motion.settle) { appState.pantry.toggle(row.name) }
                        } label: {
                            Text(always ? "Always" : "Always?")
                                .font(MimiFont.sans(12, .semibold, relativeTo: .caption))
                                .foregroundStyle(always ? Color.mimiInk : Color.mimiInkMuted)
                                .padding(.horizontal, 10)
                                .frame(minHeight: 28)
                                // Quiet ink, not tomato: tomato is kept for the page's main action.
                                .background(always ? Color.mimiInk.opacity(0.08) : Color.clear, in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.mimiLine, lineWidth: always ? 0 : 1))
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(MimiPressStyle())
                        .accessibilityLabel(always ? "\(row.name) is always at home" : "Always keep \(row.name) at home")
                        .accessibilityAddTraits(always ? .isSelected : [])
                    }
                }
            }

        }
    }
}

/// Shown on a list until the person says where they shop: prices are U.S. averages until then.
struct RegionPrompt: View {
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(spacing: Space.sm) {
                MiIcon(.tag, size: 17, relativeTo: .subheadline)
                Text("US average prices. Use your region’s")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .symbolSize(12, weight: .semibold)
                    .foregroundStyle(Color.mimiInkMuted)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(MimiPressStyle())
        .accessibilityHint("Prices change by region. Mimi can use your region’s averages instead.")
    }
}

/// Shown on a list until the person has a pantry: one tap to set it up.
struct PantryPrompt: View {
    let open: () -> Void

    var body: some View {
        // One quiet line, not a card: the list is the point of this screen.
        Button(action: open) {
            HStack(spacing: Space.sm) {
                MiIcon(.pantry, size: 17, relativeTo: .subheadline)
                Text("Rice or oil at home? Set up your pantry")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .symbolSize(12, weight: .semibold)
                    .foregroundStyle(Color.mimiInkMuted)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(MimiPressStyle())
        .accessibilityHint("Mimi leaves what you have off your lists. You can also swipe any item left.")
    }
}

