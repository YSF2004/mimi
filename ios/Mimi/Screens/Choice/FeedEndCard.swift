import SwiftUI
import MimiCore

/// The last page of the feed: back to the top, or on to Browse.
struct FeedEndCard: View {
    let onBrowse: () -> Void
    let onRestart: () -> Void

    var body: some View {
        VStack(spacing: Space.lg) {
            Spacer()
            TomatoMark(size: 88)
            Text("That’s every pick")
                .font(.custom(MimiFont.chunky, size: 32, relativeTo: .largeTitle))
                .foregroundStyle(Color.mimiOnDark)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text(PickPromise.sentence + " Browse lists them by craving.")
                .mimiText(.body)
                .foregroundStyle(Color.mimiOnDark.opacity(0.75))
                .multilineTextAlignment(.center)
            Spacer()
            Button("Back to today’s pick", action: onRestart)
                .buttonStyle(TonightButtonStyle(kind: .primary))
            Button("Browse by craving", action: onBrowse)
                .buttonStyle(TonightButtonStyle(kind: .outline))
        }
        .padding(.horizontal, Space.xl)
        .padding(.bottom, Space.lg)
        .padding(.top, 120)
        .background(Color.mimiSurfaceInverse)
    }
}
