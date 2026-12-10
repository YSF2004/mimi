import SwiftUI

/// What each app-wide sheet shows.
struct AppSheetContent: View {
    let sheet: AppSheet
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router

    var body: some View {
        switch sheet {
        case .list:
            NavigationStack {
                GroceryListView()
                    .withMealDetailDestination()
                    .environment(\.sheetZoomAllowed, false)
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(28)
            // Grows out of the button that opened it, and shrinks back into it.
            .zoomDestination(router.sheetZoomSource)
        case .preferences:
            OnboardingView(mode: .edit, initial: appState.effectivePreferences)
        case .settings:
            NavigationStack { SettingsView() }
        }
    }
}
