#if DEBUG
import SwiftUI
import MimiCore

/// The shop's Live Activity in every state, drawn in the app for design reviews
/// (-mimiActivity YES): the Lock Screen banner just after the first tick, halfway and done, and
/// the Dynamic Island's compact, minimal and expanded shapes. The system draws the real ones; this
/// draws the same views on the same backgrounds by hand. Debug builds only.
struct ActivityGallery: View {
    @Environment(AppState.self) private var appState

    private var meal: Meal? { appState.pick(on: .now) }

    private func state(bought: Int) -> ShoppingAttributes.ContentState {
        guard let meal else { return .init(left: 0, total: 0) }
        let rows = groupByAisle(buildList([meal], servings: appState.servings).rows).flatMap(\.rows)
        let progress = shoppingProgress(toBuy: rows, checked: Set(rows.prefix(bought).map(\.id)))
        return .init(
            left: progress.left, total: progress.total,
            nextRowId: progress.next?.id, nextName: progress.next?.name,
            nextAmount: progress.next?.buyText, nextAisle: progress.next?.aisle.rawValue
        )
    }

    var body: some View {
        let total = state(bought: 0).total
        let first = state(bought: 1)
        let half = state(bought: total / 2)
        let done = state(bought: total)
        let name = meal?.name ?? "Dinner"

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                label("Lock Screen")
                banner(name, first)
                banner(name, half)
                banner(name, done)

                label("Dynamic Island")
                HStack(spacing: 0) {
                    TomatoMark(size: 20)
                    Spacer()
                    ShoppingCount(state: half, size: .compact)
                }
                .padding(.horizontal, 12)
                .frame(width: 250, height: 37)
                .background(Capsule().fill(.black))
                .frame(maxWidth: .infinity)

                HStack(spacing: 12) {
                    Spacer()
                    ShoppingCount(state: half, size: .minimal)
                        .frame(width: 37, height: 37)
                        .background(Circle().fill(.black))
                    ShoppingCount(state: done, size: .minimal)
                        .frame(width: 37, height: 37)
                        .background(Circle().fill(.black))
                    Spacer()
                }

                expanded(name, half)
                expanded(name, done)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(LinearGradient(colors: [Color(red: 0.25, green: 0.33, blue: 0.45), Color(red: 0.12, green: 0.14, blue: 0.2)], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }

    private func banner(_ name: String, _ state: ShoppingAttributes.ContentState) -> some View {
        ShoppingActivityView(mealName: name, state: state)
            .background(Color.mimiSurfaceInverse)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func expanded(_ name: String, _ state: ShoppingAttributes.ContentState) -> some View {
        VStack(spacing: Space.sm) {
            HStack {
                TomatoMark(size: 28).padding(.leading, Space.xs)
                Spacer()
                Text(name)
                    .font(MimiFont.serif(15, relativeTo: .headline))
                    .foregroundStyle(Color.mimiOnDark)
                    .lineLimit(1)
                Spacer()
                ShoppingCount(state: state).padding(.trailing, Space.xs)
            }
            VStack(spacing: Space.sm) {
                ShoppingBar(state: state)
                ShoppingNext(state: state)
            }
            .padding(.horizontal, Space.xs)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 44, style: .continuous).fill(.black))
    }

    private func label(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white.opacity(0.7))
    }
}
#endif
