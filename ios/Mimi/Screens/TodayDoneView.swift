import SwiftUI
import UserNotifications
import MimiCore

/// Choice once today's swap is made: the dinner, what it saved, the week filling in, and
/// tomorrow's pick, named ahead so there's a reason to come back at 5pm.
struct TodayDoneView<MoreMenu: View>: View {
    let entry: LedgerEntry
    let onRepick: () -> Void
    let menu: MoreMenu

    @Environment(AppState.self) private var appState
    @State private var cooking: Meal?
    @State private var openMeal: MealRoute?
    /// Whether the 5pm reminder is on; nil until checked.
    @State private var remindersOn: Bool?

    private var dinner: Meal? { appState.meals.first { $0.id == entry.swapId } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xl) {
                HStack(spacing: Space.md) {
                    Text("\(Date.now.formatted(.dateTime.weekday(.wide))) dinner")
                        .font(.custom(MimiFont.chunky, size: 24, relativeTo: .title2))
                        .foregroundStyle(Color.mimiOnDark)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Space.sm)
                    menu
                }

                if let dinner { today(dinner) }

                VStack(alignment: .leading, spacing: Space.lg) {
                    WeekDots(days: appState.swapWeek)
                    DinnerMeter(progress: appState.dinners)
                }

                if let next = appState.tomorrowsPick { tomorrow(next) }
            }
            .padding(.horizontal, Space.xl)
            .padding(.top, Space.xs)
            .padding(.bottom, Space.xxl)
        }
        .scrollIndicators(.hidden)
        .background(Color.mimiSurfaceInverse.ignoresSafeArea())
        .fullScreenCover(item: $cooking) { CookModeView(meal: $0, servings: appState.servings) }
        .navigationDestination(item: $openMeal) { MealDetailView(mealId: $0.mealId) }
        .task { await checkReminders() }
    }

    // MARK: Today

    private func today(_ dinner: Meal) -> some View {
        let cooked = appState.cookedToday

        return VStack(alignment: .leading, spacing: Space.lg) {
            Button { openMeal = MealRoute(mealId: dinner.id) } label: {
                MealPhotoView(meal: dinner, monogramSize: 64)
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(alignment: .topTrailing) {
                        if cooked {
                            Label("Cooked", systemImage: "checkmark")
                                .mimiText(.label)
                                .foregroundStyle(Color.mimiSurfaceInverse)
                                .padding(.horizontal, Space.md)
                                .padding(.vertical, 6)
                                .background(Color.mimiHighlight, in: Capsule())
                                .padding(Space.md)
                        }
                    }
            }
            .buttonStyle(MimiPressStyle())
            .accessibilityLabel(dinner.name)
            .accessibilityHint("Opens the recipe")

            VStack(alignment: .leading, spacing: Space.xs) {
                Text(dinner.name)
                    .font(.custom(MimiFont.chunky, size: 32, relativeTo: .title))
                    .foregroundStyle(Color.mimiOnDark)
                    .fixedSize(horizontal: false, vertical: true)
                if entry.savedCents > 0 {
                    Text("+\(Format.money(entry.savedCents)) saved today · estimated")
                        .mimiText(.label)
                        .foregroundStyle(Color.mimiHighlight)
                }
            }

            if cooked {
                Text("Done for today. See you tomorrow.")
                    .mimiText(.body)
                    .foregroundStyle(Color.mimiOnDark.opacity(0.8))
            } else {
                VStack(spacing: Space.sm) {
                    Button { cooking = dinner } label: { Text("Cook it") }
                        .buttonStyle(TonightButtonStyle(kind: .primary, icon: .asset(MimiIcon.cookFill.rawValue)))
                    Button("Open my list") {
                        if appState.chosenMealId == dinner.id {
                            appState.showList = true
                        } else {
                            appState.choose(dinner.id, comparedTo: entry.originalId)
                        }
                    }
                    .buttonStyle(TonightButtonStyle(kind: .outline))
                    Button("Pick a different dinner", action: onRepick)
                        .mimiText(.label)
                        .foregroundStyle(Color.mimiOnDark.opacity(0.75))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
        }
    }

    // MARK: Tomorrow

    private func tomorrow(_ pair: SwapPair) -> some View {
        let c = compareMeals(pair.original, pair.swap)

        return VStack(alignment: .leading, spacing: Space.md) {
            Text("Tomorrow")
                .mimiText(.heading)
                .foregroundStyle(Color.mimiOnDark)
                .accessibilityAddTraits(.isHeader)
            Button { openMeal = MealRoute(mealId: pair.swap.id) } label: {
                HStack(spacing: Space.md) {
                    MealPhotoView(meal: pair.swap, monogramSize: 20)
                        .frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(pair.swap.name)
                            .mimiText(.body)
                            .foregroundStyle(Color.mimiOnDark)
                            .lineLimit(2)
                        if c.priceSavingsPct > 0 {
                            Text("\(c.priceSavingsPct)% less than \(pair.original.name.lowercased())")
                                .mimiText(.bodySmall)
                                .foregroundStyle(Color.mimiOnDark.opacity(0.72))
                                .lineLimit(2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(MimiPressStyle())
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens the recipe")

            if remindersOn == false {
                Button("Remind me at 5pm") {
                    Task {
                        remindersOn = await TonightReminder.enable(pairs: appState.dailyPairs, firstDay: appState.firstDay)
                    }
                }
                .buttonStyle(TonightButtonStyle(kind: .outline))
            } else if remindersOn == true {
                Label("Mimi will name it at 5pm", systemImage: "bell")
                    .mimiText(.bodySmall)
                    .foregroundStyle(Color.mimiOnDark.opacity(0.72))
            }
        }
    }

    private func checkReminders() async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let scheduled = pending.contains { $0.identifier.hasPrefix(TonightReminder.prefix) }
        let authorized = await center.notificationSettings().authorizationStatus == .authorized
        remindersOn = scheduled && authorized
    }
}
