import SwiftUI
import MimiCore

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
                Text("Saved on this iPhone. Used in every meal with \(item.name.lowercased()).")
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
