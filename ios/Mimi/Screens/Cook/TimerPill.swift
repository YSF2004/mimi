import SwiftUI
import MimiCore

/// "STEP 3 · 2:41" with a ring that empties; turns tomato and says Done when it's up.
struct TimerPill: View {
    let timer: CookTimer
    let now: Date
    let onClose: () -> Void

    var body: some View {
        let left = timer.remaining(at: now)
        let done = left == 0
        HStack(spacing: Space.sm) {
            ZStack {
                Circle().stroke(Color.mimiOnDark.opacity(0.2), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: done ? 1 : CGFloat(left) / CGFloat(max(timer.seconds, 1)))
                    .stroke(done ? Color.mimiOnDark : Color.mimiHighlight, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: left)
            }
            .frame(width: 22, height: 22)
            VStack(alignment: .leading, spacing: 0) {
                Text("STEP \(timer.step + 1)")
                    .font(MimiFont.sans(11, .medium, relativeTo: .caption2))
                    .opacity(0.7)
                Text(done ? "Ready" : String(format: "%d:%02d", left / 60, left % 60))
                    .font(MimiFont.sans(16, .semibold, relativeTo: .headline))
                    .monospacedDigit()
            }
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .symbolSize(11, weight: .bold)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(done ? "Dismiss timer" : "Cancel timer")
        }
        .foregroundStyle(Color.mimiOnDark)
        .padding(.leading, Space.md)
        .padding(.vertical, 6)
        .background(done ? Color.mimiActionFill : Color.mimiOnDark.opacity(0.12), in: Capsule())
        .scaleEffect(done ? 1.05 : 1)
        .animation(Motion.settle, value: done)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(done ? "Step \(timer.step + 1) timer done" : "Step \(timer.step + 1) timer, \(left / 60) minutes \(left % 60) seconds left")
        // The spoken label changes every second; Voice Control needs a name that holds still.
        .accessibilityInputLabels(done ? ["Dismiss timer", "Timer"] : ["Cancel timer", "Timer"])
    }
}
