import SwiftUI
import MimiCore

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
