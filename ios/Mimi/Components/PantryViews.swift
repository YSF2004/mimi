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
                    Label("ALREADY AT HOME", systemImage: "house.fill")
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
                                .font(.custom("Inter-SemiBold", size: 12, relativeTo: .caption))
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

/// Shown on a list until the person has a pantry: one tap to set it up.
struct PantryPrompt: View {
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(spacing: Space.md) {
                Image(systemName: "house.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.mimiOnDark)
                    .frame(width: 40, height: 40)
                    .background(Color.mimiAccentFill, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("Got rice, oil or spices at home?")
                        .mimiText(.label)
                        .foregroundStyle(Color.mimiInk)
                    Text("Set up your pantry and Mimi leaves them off your lists. Or swipe any item left.")
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.mimiInkMuted)
            }
            .padding(Space.lg)
            .background(Color.mimiSurfaceAccent, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(MimiPressStyle())
    }
}
