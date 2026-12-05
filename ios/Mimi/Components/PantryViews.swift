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
                HStack {
                    Label { Text("ALREADY AT HOME") } icon: { MiIcon(.pantryFill, size: 14, relativeTo: .caption) }
                        .mimiText(.eyebrow)
                        .foregroundStyle(Color.mimiInkMuted)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Text(Format.money(rows.reduce(0) { $0 + $1.priceCents }))
                        .mimiText(.label)
                        .foregroundStyle(Color.mimiInkMuted)
                }
                .padding(.top, Space.md)
                .padding(.bottom, Space.xs)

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
                            withAnimation(.snappy) { appState.pantry.toggle(row.name) }
                        } label: {
                            Text(always ? "Always" : "Always?")
                                .font(.custom("BricolageGrotesque-SemiBold", size: 12, relativeTo: .caption))
                                .foregroundStyle(always ? Color.mimiOnDark : Color.mimiAccent)
                                .padding(.horizontal, 10)
                                .frame(minHeight: 28)
                                .background(always ? Color.mimiAccentFill : Color.clear, in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.mimiAccent, lineWidth: always ? 0 : 1))
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(MimiPressStyle())
                        .accessibilityLabel(always ? "\(row.name) is always at home" : "Always keep \(row.name) at home")
                        .accessibilityAddTraits(always ? .isSelected : [])
                    }
                }
            }
            .padding(.horizontal, Space.lg)
            .padding(.bottom, Space.xs)
            .background(Color.mimiSurface.opacity(0.6), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Color.mimiLine, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
            )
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
                    .foregroundStyle(Color.mimiAccent)
                Text("US average prices. Use your region’s")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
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
                    .foregroundStyle(Color.mimiAccent)
                Text("Rice or oil at home? Set up your pantry")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.mimiInkMuted)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(MimiPressStyle())
        .accessibilityHint("Mimi leaves what you have off your lists. You can also swipe any item left.")
    }
}


/// The register estimate under a list's totals: whole packs, not just the share the dinners use.
struct RegisterEstimate: View {
    let rows: [GroceryRow]

    var body: some View {
        let total = checkout(rows)
        if total.leftoverCents > 0 {
            VStack(alignment: .leading, spacing: Space.sm) {
                Divider().overlay(Color.mimiLine)
                AdaptiveRow {
                    Text("At the register, about")
                        .mimiText(.label)
                        .foregroundStyle(Color.mimiInk)
                } trailing: {
                    Text(Format.approxMoney(total.registerCents))
                        .mimiText(.data)
                        .foregroundStyle(Color.mimiInk)
                        .contentTransition(.numericText(value: Double(total.registerCents)))
                        .animation(.snappy, value: total.registerCents)
                }
                Text("Whole packs. About \(Format.approxMoney(total.leftoverCents)) of that is left over for another day.")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
