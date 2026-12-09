import SwiftUI
import MimiCore

/// Where you are in the feed: "2 of 9" and a slim track on the right edge. Both show while you
/// swipe and fade once you settle, so a still page is only the dish (a track that stays reads as a
/// stray scroll bar).
struct FeedProgress: View {
    let index: Int
    let total: Int

    @State private var showCount = false

    var body: some View {
        let height: CGFloat = 120
        let segment = max(height / CGFloat(max(total, 1)), 10)
        HStack(spacing: 8) {
        Text("\(min(index + 1, total)) of \(total)")
            .font(MimiFont.sans(12, .medium, relativeTo: .caption2))
            .foregroundStyle(Color.mimiOnDark)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.mimiSurfaceInverse.opacity(0.85), in: Capsule())
            .opacity(showCount ? 1 : 0)
            .offset(x: showCount ? 0 : 8)
            .accessibilityHidden(true)
        Capsule()
            .fill(Color.mimiOnDark.opacity(0.18))
            .frame(width: 3, height: height)
            .overlay(alignment: .top) {
                Capsule()
                    .fill(Color.mimiOnDark.opacity(0.9))
                    .frame(width: 3, height: segment)
                    .offset(y: (height - segment) * CGFloat(index) / CGFloat(max(total - 1, 1)))
                    .animation(Motion.settle, value: index)
            }
            .opacity(showCount ? 1 : 0)
        }
        // One element for the count and the track, so VoiceOver's frame isn't a 3pt sliver.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Meal \(min(index + 1, total)) of \(total)")
        .task(id: index) {
            withAnimation(Motion.settle) { showCount = true }
            try? await Task.sleep(for: .seconds(1.4))
            withAnimation(Motion.settle) { showCount = false }
        }
    }
}
