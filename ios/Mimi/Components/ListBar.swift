import SwiftUI
import MimiCore

/// The always-there shortcut to tonight's list, like a delivery app's "View cart" bar: the meal,
/// how many items are left, and the price with the original struck through. Tap to open the list.
struct ListBar: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        if let chosen = appState.meals.first(where: { $0.id == appState.chosenMealId }) {
            let servings = appState.servings
            let list = buildList([chosen], servings: servings)
            // Count what's still to buy, the same way the list does: things already at home don't count.
            let toBuy = splitList(list, haveRowIds: appState.haveRowIds, pantry: appState.pantry).toBuy
            let left = toBuy.filter { !appState.checkedRowIds.contains($0.id) }.count
            let original = appState.meals.first { $0.id == appState.currentMealId && $0.id != chosen.id }
            let originalTotal = original.map { buildList([$0], servings: servings).totalCents }

            Button {
                appState.showList = true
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
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(Format.money(list.totalCents))
                            .font(.custom("BricolageGrotesque-SemiBold", size: 17, relativeTo: .headline))
                            .foregroundStyle(Color.mimiOnDark)
                        if let originalTotal, originalTotal > list.totalCents {
                            Text(Format.money(originalTotal))
                                .font(.custom("BricolageGrotesque-Medium", size: 12, relativeTo: .caption))
                                .strikethrough()
                                // Full strength: at 90% it drops below 4.5:1 on the tomato bar.
                                .foregroundStyle(Color.mimiOnDark)
                        }
                    }
                    Image(systemName: "chevron.up")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color.mimiOnDark)
                        .frame(width: 28, height: 28)
                        .background(Color.mimiOnDark.opacity(0.15), in: Circle())
                }
                .padding(.leading, Space.sm)
                .padding(.trailing, Space.md)
                .padding(.vertical, Space.sm)
                .background(Color.mimiActionFill, in: Capsule())
                .shadow(color: Color.mimiSurfaceInverse.opacity(0.25), radius: 14, x: 0, y: 8)
            }
            .buttonStyle(MimiPressStyle())
            // A floating bar over the page: at accessibility sizes it would cover the content it
            // floats over. VoiceOver reads the full label below at any size.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .padding(.horizontal, Space.lg)
            .padding(.bottom, Space.sm)
            .accessibilityLabel(
                "Your list for \(chosen.name), \(left) items left, \(Format.money(list.totalCents))"
                    + (originalTotal.map { $0 > list.totalCents ? ", instead of \(Format.money($0))" : "" } ?? "")
            )
            .accessibilityHint("Opens the grocery list")
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}
