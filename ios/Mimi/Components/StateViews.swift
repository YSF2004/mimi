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

    var body: some View {
        VStack(spacing: Space.sm) {
            TomatoMark(size: 72)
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
