import SwiftUI

extension View {
    /// One yolk glint across this view's glyphs each time `trigger` changes. Off with Reduce Motion.
    func shineOnce(trigger: Int) -> some View {
        modifier(ShineOnce(trigger: trigger))
    }
}

/// The glint itself: a soft band that crosses the shape of the content, once.
struct ShineOnce: ViewModifier {
    let trigger: Int
    @State private var progress: CGFloat = 0
    @State private var visible = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay {
                GeometryReader { geo in
                    LinearGradient(
                        colors: [Color.mimiHighlight.opacity(0), Color.mimiHighlight.opacity(0.95), Color.mimiHighlight.opacity(0)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 0.45)
                    // From just off the leading edge to just off the trailing edge.
                    .offset(x: -geo.size.width * 0.45 + progress * geo.size.width * 1.45)
                }
                .mask(content)
                .opacity(visible ? 1 : 0)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            .onChange(of: trigger) {
                guard !reduceMotion else { return }
                progress = 0
                visible = true
                withAnimation(Motion.reveal.delay(0.2)) {
                    progress = 1
                } completion: {
                    visible = false
                }
            }
    }
}
