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
    /// One of Mimi's empty-state drawings: "empty-list" (a bag with only a receipt), "empty-plate"
    /// (a bare plate), "empty-search" (a magnifier over an empty bowl) or "empty-saved" (an empty
    /// recipe box). Defaults to the tomato.
    var art: String?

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
    var title: String = "That didn’t load"
    var message: String = "Nothing’s lost. Give it another try."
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
                .buttonStyle(PrimaryButtonStyle(tone: .ink))
                .fixedSize()
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Space.xxl)
        .padding(.vertical, 64)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
