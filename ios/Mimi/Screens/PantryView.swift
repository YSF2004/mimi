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
                Text("Tap what’s always on your shelf. Mimi leaves it off your lists; prices stay the same, so comparisons stay fair.")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
                    .fixedSize(horizontal: false, vertical: true)

                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: Space.sm), count: 3),
                    spacing: Space.sm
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

    /// A staple on the shelf: its drawing, faded until you have it; tap and it pops into colour with a check.
    private func tile(_ name: String) -> some View {
        let have = appState.pantry.has(name)
        let art = "pantry-" + name.lowercased().replacingOccurrences(of: " ", with: "-")
        return Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { appState.pantry.toggle(name) }
        } label: {
            VStack(spacing: 4) {
                Image(art)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 46, height: 46)
                    // Only the drawing fades when it's not picked; the circle stays solid, or it
                    // turns grey on the dark shelf.
                    .saturation(have ? 1 : 0.35)
                    .opacity(have ? 1 : 0.7)
                    // A cream label behind each staple, so dark bottles (soy sauce, sesame oil)
                    // still read on the dark-mode shelf. On the light shelf it barely shows.
                    .background(Circle().fill(Color(light: 0xFFF6EA, dark: 0xF3E6D6)).frame(width: 58, height: 58))
                    .frame(width: 58, height: 58)
                    .scaleEffect(have ? 1.06 : 1)
                    .accessibilityHidden(true)
                Text(name)
                    .font(.custom("BricolageGrotesque-SemiBold", size: 13, relativeTo: .footnote))
                    .foregroundStyle(have ? Color.mimiInk : Color.mimiInkMuted)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity, minHeight: 104)
            .padding(.horizontal, 6)
            .background(have ? Color.mimiSurfaceAccent : Color.mimiSurface, in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                    .strokeBorder(have ? Color.mimiAccent : Color.mimiLine, lineWidth: have ? 1.5 : 1)
            )
            .overlay(alignment: .topTrailing) {
                if have {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(Color.mimiOnDark)
                        .frame(width: 20, height: 20)
                        .background(Color.mimiAccentFill, in: Circle())
                        .padding(6)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .buttonStyle(MimiPressStyle())
        .accessibilityLabel(name)
        .accessibilityValue(have ? "Always at home" : "Not in pantry")
    }
}
