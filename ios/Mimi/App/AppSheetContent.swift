import SwiftUI

/// What each app-wide sheet shows.
struct AppSheetContent: View {
    let sheet: AppSheet
    @Environment(AppState.self) private var appState

    var body: some View {
        switch sheet {
        case .list:
            NavigationStack {
                GroceryListView()
                    .withMealDetailDestination()
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(28)
        case .preferences:
            OnboardingView(mode: .edit, initial: appState.effectivePreferences)
        case .settings:
            NavigationStack { SettingsView() }
        }
    }
}
