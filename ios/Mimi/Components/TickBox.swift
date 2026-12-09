import SwiftUI

/// The list's checkbox. Checking it fills the circle with tomato and the tick draws itself in;
/// unchecking runs it back.
struct TickBox: View {
    let isChecked: Bool
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 28

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.mimiInkMuted, lineWidth: 2)
                .opacity(isChecked ? 0 : 1)
            Circle()
                .fill(Color.mimiAccent)
                .scaleEffect(isChecked ? 1 : 0.4)
                .opacity(isChecked ? 1 : 0)
            TickShape()
                .trim(from: 0, to: isChecked ? 1 : 0)
                .stroke(Color.mimiOnDark, style: StrokeStyle(lineWidth: size * 0.1, lineCap: .round, lineJoin: .round))
                .padding(size * 0.18)
        }
        .frame(width: size, height: size)
        .animation(Motion.reveal, value: isChecked)
        .accessibilityHidden(true)
    }
}
