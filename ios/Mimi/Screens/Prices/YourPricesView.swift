import SwiftUI
import MimiCore

/// Every ingredient with the price Mimi uses for it. Tap one to enter what you pay.
struct YourPricesView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    /// Off when pushed from Settings, where Back is the way out.
    var showsDone = true
    @State private var query = ""

    /// Mimi's own prices, for the person's region, as the reference for each ingredient.
    private var items: [PriceableIngredient] { priceableIngredients(applyingRegion(Fixtures.meals, appState.priceRegion)) }

    private var filtered: [PriceableIngredient] {
        let q = query.trimmingCharacters(in: .whitespaces)
        return q.isEmpty ? items : items.filter { $0.name.localizedCaseInsensitiveContains(q) }
    }

    var body: some View {
        let yours = filtered.filter { appState.userPrices[$0.name] != nil }
        let rest = filtered.filter { appState.userPrices[$0.name] == nil }

        List {
            Section {
                HStack(alignment: .top, spacing: Space.md) {
                    TomatoMark(size: 40)
                    Text("Enter what you pay at your store. Mimi uses it in every meal and list, on this iPhone only.")
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                }
                .listRowBackground(Color.clear)
            }
            Section {
                NavigationLink {
                    RegionView()
                } label: {
                    HStack {
                        Text("Where you shop").mimiText(.body).foregroundStyle(Color.mimiInk)
                        Spacer()
                        Text(appState.priceRegion?.name ?? "US average")
                            .mimiText(.bodySmall)
                            .foregroundStyle(Color.mimiInkMuted)
                    }
                }
                .mimiRow()
            }
            if !yours.isEmpty {
                Section {
                    ForEach(yours) { row($0) }
                } header: {
                    MimiSectionHeader("Your prices")
                }
            }
            Section {
                ForEach(rest) { row($0) }
            } header: {
                MimiSectionHeader(yours.isEmpty ? "Ingredients" : "Mimi’s prices")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.mimiBg)
        .searchable(text: $query, prompt: "Find an ingredient")
        .navigationTitle("Your prices")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: PriceableIngredient.self) { PriceEditorView(item: $0) }
        .toolbar {
            if showsDone {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func row(_ item: PriceableIngredient) -> some View {
        let mine = appState.userPrices[item.name]
        return NavigationLink(value: item) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiInk)
                    Text(mine == nil ? sourceCaption(item.referenceSource) : "Yours")
                        .mimiText(.bodySmall)
                        .foregroundStyle(mine == nil ? Color.mimiInkMuted : Color.mimiAccent)
                }
                Spacer()
                Text(mine.map(PriceText.shelf) ?? PriceText.reference(item))
                    .mimiText(.label)
                    .monospacedDigit()
                    .foregroundStyle(Color.mimiInk)
            }
            .accessibilityElement(children: .combine)
        }
        .mimiRow()
    }
}
