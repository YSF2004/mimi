import SwiftUI
import MimiCore

/// Everything that's set once and left alone, on one plain grouped screen. The ⋯ menu on Choice
/// keeps only what you can do with the dish in front of you.
struct SettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var editingGoal = false

    var body: some View {
        @Bindable var appState = appState

        Form {
            Section("Your meals") {
                Button("Goal and foods to skip") { editingGoal = true }
                    .foregroundStyle(Color.mimiInk)
            }
            .mimiRow()

            Section("Shopping") {
                NavigationLink("Always at home") { PantryView(embedded: true) }
                NavigationLink("Where you shop") { RegionView(showsDone: false) }
                NavigationLink("Your prices") { YourPricesView(showsDone: false) }
            }
            .mimiRow()

            Section {
                Toggle("Sounds", isOn: $appState.soundsOn)
                    .tint(Color.mimiAccentFill)
            }
            .mimiRow()

            if !appState.taste.isEmpty {
                Section {
                    Button("Reset picks", role: .destructive) { appState.taste = TasteProfile() }
                } footer: {
                    Text("Picks learn from what you choose and skip, on this phone only.")
                }
                .mimiRow()
            }

            Section {
                NavigationLink("About mimi") { AboutView(showsDone: false) }
            }
            .mimiRow()
        }
        .scrollContentBackground(.hidden)
        .background(Color.mimiBg)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
        .sheet(isPresented: $editingGoal) {
            OnboardingView(mode: .edit, initial: appState.effectivePreferences)
                .environment(appState)
        }
    }
}
