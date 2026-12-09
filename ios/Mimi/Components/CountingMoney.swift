import SwiftUI
import MimiCore

/// A money figure that counts to its new value instead of jumping, in whole approximate dollars
/// like the rest of the list. Style it like any Text.
struct CountingMoney: View, Animatable {
    var cents: Double

    var animatableData: Double {
        get { cents }
        set { cents = newValue }
    }

    var body: some View {
        Text(Format.approxMoney(Int(cents.rounded())))
    }
}
