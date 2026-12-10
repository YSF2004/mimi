import SwiftUI
import MimiCore

/// How Mimi prices food, in plain words. Said in About and in the sheet behind every price source
/// line, from this one list, so the two never drift apart.
enum PriceSources {
    static var lines: [String] {
        [
            "Staples like chicken breast, rice, eggs, beans and ground beef use U.S. city average retail prices from the Bureau of Labor Statistics (Average Price Data), for \(USAveragePrices.periodLabel), via FRED at the Federal Reserve Bank of St. Louis.",
            "Many other ingredients, like pasta, feta, salmon, butter and canned tomatoes, use the median of real US shelf prices that people logged at stores between \(StorePrices.periodLabel), from Open Prices by Open Food Facts (prices.openfoodfacts.org, ODbL). Each one is the median of at least 3 prices from at least 2 stores. These prices lean toward the stores and brands that contributors shop at.",
            "Set where you shop and Mimi uses your region’s BLS averages (Northeast, Midwest, South or West) where BLS publishes them, and the median of store prices logged in your region where there are at least 5 from 3 stores. BLS averages are never replaced by logged prices.",
            "Everything else uses sample prices, labeled as such. All prices are estimates, not live prices at your store.",
            "Pack sizes on the list are common US shelf sizes, not a particular store’s. The register estimate prices whole packs at the same price per ounce, so what’s left over is counted too.",
            "Prices you enter stay on this iPhone.",
        ]
    }
}

/// The source line under a price, with a small info mark: "Est. prices, Dec 2026 ⓘ". Set inside
/// a `PriceSourcesButton`, which makes the tap open the explanation.
func priceSourceText(_ line: String) -> Text {
    Text("\(line) \(Image(systemName: "info.circle"))")
}

/// Wraps what a screen says about price, so a tap anywhere on it opens where the prices come
/// from. The whole wrapped block is the target, never just one small line.
struct PriceSourcesButton<Label: View>: View {
    /// Every source behind these prices, e.g. "US avg (BLS, Oct 2026) + sample prices (Dec 2026)".
    let summary: String
    @ViewBuilder let label: Label
    @State private var showing = false

    var body: some View {
        Button { showing = true } label: {
            label
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(MimiPressStyle())
        .accessibilityHint("Shows where the prices come from")
        // The button reads the whole price sentence; Voice Control needs something short.
        .accessibilityInputLabels(["Prices", "Where prices come from"])
        .sheet(isPresented: $showing) { PriceSourcesView(summary: summary) }
    }
}

/// Where the prices come from: the sources behind the prices you were looking at, then how each
/// source works.
struct PriceSourcesView: View {
    let summary: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(summary)
                        .mimiText(.body)
                        .foregroundStyle(Color.mimiInk)
                        .fixedSize(horizontal: false, vertical: true)
                        .mimiRow()
                } header: {
                    MimiSectionHeader("These prices")
                }
                Section {
                    ForEach(PriceSources.lines, id: \.self) { line in
                        Text(line)
                            .mimiText(.bodySmall)
                            .foregroundStyle(Color.mimiInk)
                            .fixedSize(horizontal: false, vertical: true)
                            .mimiRow()
                    }
                } header: {
                    MimiSectionHeader("How Mimi prices food")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.mimiBg)
            .navigationTitle("Where prices come from")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(Color.mimiInk)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
