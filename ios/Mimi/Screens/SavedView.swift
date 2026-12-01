import SwiftUI
import MimiCore

struct SavedView: View {
    @Environment(\.mealRepository) private var repository
    @Environment(AppState.self) private var appState

    @State private var phase: LoadPhase<[Meal]> = .loading
    @State private var attempt = 0

    var body: some View {
        Group {
            switch phase {
            case .loading:
                LoadingStateView()
            case .failed:
                ErrorStateView { attempt += 1 }
            case .loaded(let meals):
                content(meals.filter { appState.isSaved($0.id) })
            }
        }
        .mimiScreen()
        .toolbar(.hidden, for: .navigationBar)
        .task(id: "\(attempt)-\(appState.pricesVersion)") {
            phase = .loading
            do {
                phase = .loaded(try await repository.all())
            } catch {
                phase = .failed
            }
        }
    }

    @ViewBuilder
    private func content(_ saved: [Meal]) -> some View {
        if saved.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                title
                EmptyStateView(
                    title: "Nothing saved yet",
                    message: "Tap the heart on a meal you want to come back to."
                )
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.sm)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.xl) {
                    title
                    LazyVGrid(
                        columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)],
                        alignment: .leading,
                        spacing: Space.xl
                    ) {
                        ForEach(saved) { meal in
                            NavigationLink(value: MealRoute(mealId: meal.id)) {
                                MealCardContent(meal: meal)
                            }
                            .buttonStyle(.plain)
                            .overlay(alignment: .topTrailing) {
                                SaveHeartButton(mealName: meal.name, isSaved: true) {
                                    appState.toggleSaved(meal.id)
                                }
                                .padding(2)
                            }
                        }
                    }
                }
                .padding(.horizontal, Space.xl)
                .padding(.top, Space.sm)
                .padding(.bottom, Space.xxl)
            }
        }
    }

    private var title: some View {
        Text("Saved")
            .mimiText(.title)
            .foregroundStyle(Color.mimiInk)
            .accessibilityAddTraits(.isHeader)
    }
}
