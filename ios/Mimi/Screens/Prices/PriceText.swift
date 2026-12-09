import SwiftUI
import MimiCore

enum PriceText {
    static func shelf(_ price: UserPrice) -> String {
        "\(Format.money(price.cents)) / \(price.amount == 1 ? "" : "\(price.amount.formatted()) ")\(price.unit.label)"
    }

    static func reference(_ item: PriceableIngredient) -> String {
        "\(Format.money(item.referenceCents)) / \(item.referenceUnit.label)"
    }
}
