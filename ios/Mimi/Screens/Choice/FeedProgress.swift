import SwiftUI
import MimiCore

/// Where you are in the feed: a slim track on the right edge with a segment that slides.
struct FeedProgress: View {
    let index: Int
    let total: Int

    @State private var showCount = false

    var body: some View {
        let height: CGFloat = 120
        let segment = max(height / CGFloat(max(total, 1)), 10)
        HStack(spacing: 8) {
        Text("\(min(index + 1, total)) of \(total)")
            .font(.custom("BricolageGrotesque-Medium", size: 12, relativeTo: .caption2))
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
