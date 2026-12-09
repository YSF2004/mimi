import SwiftUI
import MimiCore

/// "2–3 min" on butter-yellow, "145°F" on tomato: the numbers a cook glances back for.
struct StepCueChip: View {
    let cue: StepCue

    var body: some View {
        let isTime: Bool = { if case .time = cue { return true }; return false }()
        Label { Text(cue.text) } icon: { MiIcon(isTime ? .timer : .flame, size: 13, relativeTo: .caption) }
            .font(.custom("BricolageGrotesque-SemiBold", size: 12, relativeTo: .caption))
            .foregroundStyle(isTime ? Color.mimiInk : Color.mimiAction)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(isTime ? Color.mimiHighlight.opacity(0.3) : Color.mimiAction.opacity(0.12), in: Capsule())
    }
}
