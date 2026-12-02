import SwiftUI
import MimiCore

/// What you always keep at home. Mimi leaves these off every list; meal prices stay the same.
struct PantryView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    /// True on the List tab, where it's a section of its own rather than a sheet.
    var embedded = false

    private var others: [String] {
        let common = Set(Pantry.commonStaples.map(UserPrices.key))
        let names = Dictionary(
            Fixtures.meals.flatMap(\.ingredients).map { (UserPrices.key($0.name), $0.name) },
            uniquingKeysWith: { first, _ in first }
        )
        return appState.pantry.always.subtracting(common).compactMap { names[$0] }.sorted()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                if embedded {
                    Text("Your pantry")
                        .mimiText(.title)
                        .foregroundStyle(Color.mimiInk)
                        .accessibilityAddTraits(.isHeader)
                }
                HStack(alignment: .top, spacing: Space.md) {
                    TomatoMark(size: 48)
                    Text("Tap what you always keep at home. Mimi leaves it off your lists and favours meals that use it. Meal prices stay the same, so every comparison stays fair.")
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                LazyVGrid(
                    columns: [GridItem(.flexible(), spacing: Space.md), GridItem(.flexible(), spacing: Space.md)],
                    spacing: Space.md
                ) {
                    ForEach(Pantry.commonStaples, id: \.self) { tile($0) }
                }
                .sensoryFeedback(.selection, trigger: appState.pantry)

                if !others.isEmpty {
                    VStack(alignment: .leading, spacing: Space.sm) {
                        MimiSectionHeader("Also always at home")
                        ForEach(others, id: \.self) { name in
                            HStack {
                                Text(name)
                                    .mimiText(.body)
                                    .foregroundStyle(Color.mimiInk)
                                Spacer()
                                Button("Remove") {
                                    withAnimation(.snappy) { appState.pantry.set(name, false) }
                                }
                                .mimiText(.label)
                                .foregroundStyle(Color.mimiAction)
                                .frame(minHeight: 44)
                            }
                        }
                    }
                }
            }
            .padding(Space.xl)
        }
        .background(Color.mimiBg)
        .navigationTitle("Your pantry")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !embedded {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func tile(_ name: String) -> some View {
        let have = appState.pantry.has(name)
        return Button {
            withAnimation(.snappy) { appState.pantry.toggle(name) }
        } label: {
            HStack(spacing: Space.sm) {
                Group {
                    if have {
                        MiIcon(.pantryFill, size: 15)
                    } else {
                        Image(systemName: "plus").font(.system(size: 13, weight: .bold))
                    }
                }
                    .foregroundStyle(have ? Color.mimiOnDark : Color.mimiInkMuted)
                    .frame(width: 28, height: 28)
                    .background(have ? Color.mimiAccentFill : Color.mimiLine.opacity(0.6), in: Circle())
                Text(name)
                    .mimiText(.label)
                    .foregroundStyle(Color.mimiInk)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Space.md)
            .frame(minHeight: 60)
            .background(have ? Color.mimiSurfaceAccent : Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                    .strokeBorder(have ? Color.mimiAccent : Color.mimiLine, lineWidth: have ? 1.5 : 1)
            )
        }
        .buttonStyle(MimiPressStyle())
        .accessibilityLabel(name)
        .accessibilityValue(have ? "Always at home" : "Not in pantry")
    }
}
