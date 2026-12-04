import SwiftUI

enum LoadPhase<Value> {
    case loading
    case loaded(Value)
    case failed
}

struct LoadingStateView: View {
    var label: String = "Loading…"

    var body: some View {
        VStack(spacing: Space.md) {
            TomatoLoader(size: 44)
            Text(label)
                .mimiText(.bodySmall)
                .foregroundStyle(Color.mimiInkMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 64)
    }
}

struct EmptyStateView: View {
    let title: String
    var message: String?
    var actionTitle: String?
    var action: (() -> Void)?
    /// One of Mimi's drawings for this moment (an empty grocery bag, a blank week...). Defaults to the tomato.
    var art: String?

    @State private var bob = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Space.sm) {
            Group {
                if let art {
                    Image(art)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 112, height: 112)
                        .accessibilityHidden(true)
                } else {
                    TomatoMark(size: 72)
                }
            }
            // A slow float, so an empty screen still feels alive.
            .offset(y: bob ? -4 : 2)
            .rotationEffect(.degrees(bob ? -2 : 1.5))
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { bob = true }
            }
            .padding(.bottom, Space.sm)
            Text(title)
                .mimiText(.heading)
                .foregroundStyle(Color.mimiInk)
            if let message {
                Text(message)
                    .mimiText(.body)
                    .foregroundStyle(Color.mimiInkMuted)
            }
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(PrimaryButtonStyle())
                    .fixedSize()
                    .padding(.top, Space.sm)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Space.xxl)
        .padding(.vertical, 64)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ErrorStateView: View {
    var title: String = "Something went wrong"
    var message: String = "That didn't load. Mind trying again?"
    let retry: () -> Void

    var body: some View {
        VStack(spacing: Space.lg) {
            // A tipped-over tomato: something spilled.
            TomatoMark(size: 72)
                .rotationEffect(.degrees(-18))
            Text(title)
                .mimiText(.heading)
                .foregroundStyle(Color.mimiInk)
            Text(message)
                .mimiText(.body)
                .foregroundStyle(Color.mimiInkMuted)
            Button("Try again", action: retry)
                .buttonStyle(PrimaryButtonStyle(tone: .ink, icon: .system("arrow.clockwise")))
                .fixedSize()
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Space.xxl)
        .padding(.vertical, 64)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
