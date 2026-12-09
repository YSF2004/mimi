import SwiftUI

/// A small burst of tomato and yolk dots from the center, once, when the view appears. For the one
/// moment the list is finished. Nothing is drawn with Reduce Motion on.
struct Burst: View {
    private static let count = 14
    @State private var fired = false
    @State private var faded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if !reduceMotion {
                ForEach(0..<Self.count, id: \.self) { i in
                    let angle = Double(i) / Double(Self.count) * 2 * .pi + (i.isMultiple(of: 2) ? 0.2 : 0)
                    let reach: CGFloat = i.isMultiple(of: 3) ? 120 : 92
                    Circle()
                        .fill(i.isMultiple(of: 2) ? Color.mimiActionFill : Color.mimiHighlight)
                        .frame(width: i.isMultiple(of: 3) ? 9 : 6)
                        .offset(x: fired ? cos(angle) * reach : 0, y: fired ? sin(angle) * reach * 0.6 : 0)
                        .scaleEffect(faded ? 0.3 : 1)
                        .opacity(faded ? 0 : 1)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(Motion.celebrate) { fired = true }
            withAnimation(.easeOut(duration: 0.5).delay(0.3)) { faded = true }
        }
    }
}
