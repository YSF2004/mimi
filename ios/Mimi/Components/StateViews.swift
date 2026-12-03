import SwiftUI

enum LoadPhase<Value> {
    case loading
    case loaded(Value)
    case failed
}

/// Shown only if loading takes longer than `delay`, so fast loads don't flash a spinner.
struct LoadingStateView: View {
    var label: String = "Loading…"
    var delay: Duration = .milliseconds(300)

    @State private var isVisible = false

    var body: some View {
        VStack(spacing: Space.md) {
            ProgressView().tint(Color.mimiAccent)
            Text(label)
                .mimiText(.bodySmall)
                .foregroundStyle(Color.mimiInkMuted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 64)
        .opacity(isVisible ? 1 : 0)
        .accessibilityHidden(!isVisible)
        .task {
            // Cancelled when loading finishes first: never show it then.
            guard (try? await Task.sleep(for: delay)) != nil else { return }
            withAnimation(.easeIn(duration: 0.2)) { isVisible = true }
        }
    }
}

struct EmptyStateView: View {
    let title: String
    var message: String?
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: Space.sm) {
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
            Text(title)
                .mimiText(.heading)
                .foregroundStyle(Color.mimiInk)
            Text(message)
                .mimiText(.body)
                .foregroundStyle(Color.mimiInkMuted)
            Button("Try again", action: retry)
                .buttonStyle(PrimaryButtonStyle(tone: .ink))
                .fixedSize()
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Space.xxl)
        .padding(.vertical, 64)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
