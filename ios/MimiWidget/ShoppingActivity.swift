import ActivityKit
import AppIntents

// The shop in progress, on the Lock Screen and in the Dynamic Island. Compiled into the app and
// the widget extension: the app starts and updates it (ShoppingTrip), the extension draws it.

struct ShoppingAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var left: Int
        var total: Int
        /// The next thing to pick up, in the order you walk the store. Nil once it's all bought.
        var nextRowId: String?
        var nextName: String?
        /// "1 block (14 oz)"
        var nextAmount: String?
        var nextAisle: String?

        var bought: Int { total - left }
        var isDone: Bool { left == 0 }
    }

    let mealId: String
    let mealName: String
}

/// "Got it" on the Lock Screen: ticks off the item it shows, without unlocking or opening Mimi.
/// A Live Activity intent always runs in the app, which owns the list; the extension only needs
/// the type, to put it on a button.
struct GotItIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Got it"
    static let description = IntentDescription("Ticks off the item shown on your Lock Screen.")
    static let isDiscoverable = false

    @Parameter(title: "Item")
    var rowId: String

    init() {}

    init(rowId: String) {
        self.rowId = rowId
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        #if !MIMI_WIDGET
        AppState.shared.markBought(rowId)
        #endif
        return .result()
    }
}
