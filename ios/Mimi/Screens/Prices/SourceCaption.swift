import MimiCore

/// Where a reference price comes from, in a few words under it.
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
