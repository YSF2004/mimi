import SwiftUI
import MimiCore

/// "What does takeout usually cost you?" One number, the person's own estimate, used only to
/// show how much a home-cooked swap saves against ordering in.
struct TakeoutView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var dollars: Double?

    private let presets = [12, 15, 18, 22, 25]

    var body: some View {
        Form {
            Section {
                Text("What does a takeout dinner for one usually cost you, with fees and tip? Mimi compares it with cooking at home. It's your estimate, and it's only used for this comparison.")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiInkMuted)
                    .fixedSize(horizontal: false, vertical: true)
                    .listRowBackground(Color.clear)
            }

            Section {
                HStack(spacing: Space.sm) {
                    Text("$")
                        .mimiText(.data)
                        .foregroundStyle(Color.mimiInkMuted)
                    TextField((18.0).formatted(.number.precision(.fractionLength(2))), value: $dollars, format: .number.precision(.fractionLength(2)))
                        .keyboardType(.decimalPad)
                        .mimiText(.data)
                        .accessibilityLabel("Takeout price, in dollars")
                }
                .mimiRow()
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Space.sm) {
                        ForEach(presets, id: \.self) { preset in
                            ChipButton(title: "$\(preset)", isSelected: dollars == Double(preset)) {
                                dollars = Double(preset)
                            }
                        }
                    }
                }
                .mimiRow()
            } header: {
                MimiSectionHeader("Takeout dinner for one")
            }

            if appState.takeoutCents != nil {
                Section {
                    Button("Stop comparing with takeout", role: .destructive) {
                        appState.takeoutCents = nil
                        dismiss()
                    }
                    .mimiRow()
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.mimiBg)
        .navigationTitle("Takeout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    if let dollars, dollars > 0, dollars < 1000 {
                        appState.takeoutCents = Int((dollars * 100).rounded())
                    }
                    dismiss()
                }
                .disabled((dollars ?? 0) <= 0)
            }
        }
        .onAppear {
            if let cents = appState.takeoutCents { dollars = Double(cents) / 100 }
        }
    }
}

/// On Tonight, under the receipt: tonight at home against the person's usual takeout.
struct TakeoutStrip: View {
    @Environment(AppState.self) private var appState
    let swap: Meal
    let edit: () -> Void

    var body: some View {
        Button(action: edit) {
            HStack(spacing: Space.md) {
                Image(systemName: "bag")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.mimiHighlight)
                    .frame(width: 36, height: 36)
                    .background(Color.mimiOnDark.opacity(0.1), in: Circle())
                    .accessibilityHidden(true)
                if let takeout = appState.takeoutCents {
                    let less = takeout - swap.priceCentsPerServing
                    VStack(alignment: .leading, spacing: 2) {
                        Text(less > 0 ? "\(Format.money(less)) less than takeout" : "About the same as takeout")
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiOnDark)
                        Text("Takeout usually costs you \(Format.money(takeout)) (your estimate)")
                            .mimiText(.bodySmall)
                            .foregroundStyle(Color.mimiOnDark.opacity(0.7))
                    }
                } else {
                    Text("Compare with takeout")
                        .mimiText(.label)
                        .foregroundStyle(Color.mimiOnDark)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.mimiOnDark.opacity(0.6))
            }
            .padding(Space.md)
            .background(Color.mimiOnDark.opacity(0.06), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(MimiPressStyle())
        .accessibilityHint(appState.takeoutCents == nil ? "Set what takeout usually costs you" : "Edit your takeout estimate")
    }
}
