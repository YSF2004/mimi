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
                    Text("Enter what you pay at your store. Mimi uses it in every dinner, swap and list, on this iPhone only.")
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

/// "$3.49 for 1 lb" in, per-serving prices everywhere out.
struct PriceEditorView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let item: PriceableIngredient

    @State private var dollars: Double?
    @State private var amount: Double? = 1
    @State private var unit: PackageUnit = .lb
    @FocusState private var priceFocused: Bool

    private var draft: UserPrice? {
        guard let dollars, let amount else { return nil }
        let price = UserPrice(cents: Int((dollars * 100).rounded()), amount: amount, unit: unit)
        return price.isValid ? price : nil
    }

    var body: some View {
        let existing = appState.userPrices[item.name]

        Form {
            Section {
                HStack(spacing: Space.sm) {
                    Text("$")
                        .mimiText(.data)
                        .foregroundStyle(Color.mimiInkMuted)
                    TextField(
                        (Double(item.referenceCents) / 100).formatted(.number.precision(.fractionLength(2))),
                        value: $dollars,
                        format: .number.precision(.fractionLength(2))
                    )
                    .keyboardType(.decimalPad)
                    .focused($priceFocused)
                    .mimiText(.data)
                    .accessibilityLabel("Price you pay, in dollars")
                }
                .mimiRow()
                HStack {
                    Text("for")
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiInkMuted)
                    TextField("1", value: $amount, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 80)
                        .accessibilityLabel("Package size")
                    Picker("Unit", selection: $unit) {
                        ForEach(item.family.packageUnits, id: \.self) { Text($0.label).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                .mimiRow()
            } header: {
                MimiSectionHeader("What you pay")
            } footer: {
                if item.purchaseYield != 1 {
                    Text("Price it as you buy it, dry. Cooked, it weighs about \(item.purchaseYield.formatted())× as much, and Mimi accounts for that.")
                }
            }

            Section {
                HStack {
                    Text(sourceCaption(item.referenceSource))
                        .mimiText(.bodySmall)
                        .foregroundStyle(Color.mimiInkMuted)
                    Spacer()
                    Text(PriceText.reference(item))
                        .mimiText(.label)
                        .monospacedDigit()
                }
                .mimiRow()
            } header: {
                MimiSectionHeader("Mimi’s price")
            }

            if existing != nil {
                Section {
                    Button("Use Mimi’s price instead", role: .destructive) {
                        appState.setPrice(nil, for: item.name)
                        dismiss()
                    }
                    .mimiRow()
                }
            }

            Section {
                EmptyView()
            } footer: {
                Text("Saved on this iPhone. Used in every dinner with \(item.name.lowercased()).")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.mimiBg)
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    appState.setPrice(draft, for: item.name)
                    dismiss()
                }
                .disabled(draft == nil)
            }
        }
        .onAppear {
            if let existing {
                dollars = Double(existing.cents) / 100
                amount = existing.amount
                unit = existing.unit
            } else {
                unit = item.referenceUnit
                priceFocused = true
            }
        }
    }
}

/// Opens the price editor straight from a grocery row.
struct PriceEditorSheet: View {
    let item: PriceableIngredient
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PriceEditorView(item: item)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
        }
    }
}

enum PriceText {
    static func shelf(_ price: UserPrice) -> String {
        "\(Format.money(price.cents)) / \(price.amount == 1 ? "" : "\(price.amount.formatted()) ")\(price.unit.label)"
    }

    static func reference(_ item: PriceableIngredient) -> String {
        "\(Format.money(item.referenceCents)) / \(item.referenceUnit.label)"
    }
}

func sourceCaption(_ source: PriceSource) -> String {
    switch source {
    case .sample: return "Sample price"
    case .usAverage: return "\(source.scopeName) avg · BLS, \(USAveragePrices.periodLabel)"
    case .store:
        let count = source.storePrice?.priceCount ?? 0
        return "\(source.scopeName) store median · \(count) prices, \(StorePrices.periodLabel)"
    case .yours: return "Yours"
    }
}
