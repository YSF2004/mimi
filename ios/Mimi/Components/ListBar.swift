import SwiftUI
import MimiCore

/// The always-there shortcut to today's list, like a delivery app's "View cart" bar: the meal,
/// how many items are left, and the same register total the list shows. Tap to open the list.
struct ListBar: View {
    @Environment(AppState.self) private var appState
    @Environment(Router.self) private var router

    var body: some View {
        if let chosen = appState.meals.first(where: { $0.id == appState.chosenMealId }) {
            let servings = appState.servings
            let list = buildList([chosen], servings: servings)
            // Count what's still to buy, the same way the list does: things already at home don't count.
            let toBuy = splitList(list, haveRowIds: appState.haveRowIds, pantry: appState.pantry).toBuy
            let left = toBuy.filter { !appState.checkedRowIds.contains($0.id) }.count
            let total = Format.approxMoney(checkout(toBuy).registerCents)

            Button {
                router.open(.list, zoomingFrom: "list-bar")
            } label: {
                HStack(spacing: Space.md) {
                    MealPhotoView(meal: chosen, monogramSize: 16)
                        .frame(width: 40, height: 40)
                        .clipShape(Circle())
                        .overlay(Circle().strokeBorder(Color.mimiOnDark.opacity(0.5), lineWidth: 1.5))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(left == 0 ? "YOUR LIST · ALL SET" : "YOUR LIST · \(left) LEFT")
                            .mimiText(.eyebrow)
                            .foregroundStyle(Color.mimiOnDark)
                        Text(chosen.name)
                            .mimiText(.label)
                            .foregroundStyle(Color.mimiOnDark)
                            .lineLimit(1)
                    }
                    Spacer(minLength: Space.sm)
                    Text(total)
                        .font(MimiFont.sans(17, .semibold, relativeTo: .headline))
                        .monospacedDigit()
                        .foregroundStyle(Color.mimiOnDark)
                    Image(systemName: "chevron.up")
                        .symbolSize(13, weight: .bold)
                        .foregroundStyle(Color.mimiOnDark)
                        .frame(width: 28, height: 28)
                        .background(Color.mimiOnDark.opacity(0.15), in: Circle())
                }
                .padding(.leading, Space.sm)
                .padding(.trailing, Space.md)
                .padding(.vertical, Space.sm)
                .background(Color.mimiSurfaceInverse, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.mimiOnDark.opacity(0.1)))
                .shadow(color: Color.mimiSurfaceInverse.opacity(0.25), radius: 14, x: 0, y: 8)
            }
            .buttonStyle(MimiPressStyle())
            .sheetZoomSource("list-bar", cornerRadius: 28)
            // A floating bar over the page: at accessibility sizes it would cover the content it
            // floats over. VoiceOver reads the full label below at any size.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .padding(.horizontal, Space.lg)
            .padding(.bottom, Space.sm)
            .background(alignment: .bottom) {
                // The page fades out behind the bar, so headings slide under it instead of
                // peeking out around its corners.
                LinearGradient(colors: [Color.mimiBg.opacity(0), Color.mimiBg], startPoint: .top, endPoint: .center)
                    .padding(.top, -Space.xl)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .accessibilityLabel("Your list for \(chosen.name), \(left) items left, about \(total) at the register")
            .accessibilityHint("Opens the grocery list")
            .accessibilityInputLabels(["Your list", "Open list"])
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}
