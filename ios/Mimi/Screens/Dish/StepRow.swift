import SwiftUI
import MimiCore

/// One step on the meal page's timeline.
struct StepRow: View {
    let number: Int
    let text: String
    let isLast: Bool
    let keywords: [String]

    var body: some View {
        HStack(alignment: .top, spacing: Space.md) {
            VStack(spacing: 0) {
                Text("\(number)")
                    .font(.custom(MimiFont.chunky, size: 17, relativeTo: .headline))
                    .foregroundStyle(Color.mimiOnDark)
                    .frame(width: 34, height: 34)
                    .background(Color.mimiActionFill, in: Circle())
                if !isLast {
                    VerticalLine()
                        .stroke(Color.mimiAction.opacity(0.4), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [0.1, 7]))
                        .frame(width: 3)
                        .frame(maxHeight: .infinity)
                        .padding(.vertical, 6)
                }
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: Space.sm) {
                Text(highlighted)
                    .mimiText(.body)
                    .foregroundStyle(Color.mimiInk)
                    .fixedSize(horizontal: false, vertical: true)
                let cues = stepCues(text)
                if !cues.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(cues, id: \.self) { StepCueChip(cue: $0) }
                    }
                }
            }
            .padding(.top, 6)
            .padding(.bottom, isLast ? 0 : Space.xl)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // So the dotted line runs the full height of the step's text.
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(number). \(text)")
    }

    private var highlighted: AttributedString {
        var result = AttributedString(text)
        for range in stepHighlightRanges(text, terms: keywords) {
            if let attributed = Range(range, in: result) {
                result[attributed].font = .custom("BricolageGrotesque-SemiBold", size: 15, relativeTo: .body)
            }
        }
        return result
    }
}
