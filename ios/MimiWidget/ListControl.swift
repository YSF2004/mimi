import AppIntents
import SwiftUI
import WidgetKit

/// Opens the List tab. Compiled into the app and the widget: the Control Center control lives in
/// the widget, but the intent opens the app and runs there, as do Siri and Shortcuts.
struct OpenListIntent: AppIntent {
    static let title: LocalizedStringResource = "Open my list"
    static let description = IntentDescription("Opens your grocery list.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        #if !MIMI_WIDGET
        Router.shared.show(.list)
        #endif
        return .result()
    }
}

#if MIMI_WIDGET
/// "Open my list" for Control Center, the Lock Screen and the Action button: the list one tap
/// away in the shop, without finding the app.
struct ListControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.ysf2004.mimi.list-control") {
            ControlWidgetButton(action: OpenListIntent()) {
                Label("My list", systemImage: "checklist")
            }
        }
        .displayName("Open my list")
        .description("Your Mimi grocery list, one tap away.")
    }
}
#endif
