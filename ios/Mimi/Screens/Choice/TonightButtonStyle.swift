import SwiftUI
import MimiCore

/// Buttons on the dark screens: the same tomato main button as everywhere, and a thin cream
/// outline for the way back.
struct TonightButtonStyle: ButtonStyle {
    enum Kind { case primary, outline, subtle }
    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        if kind == .primary {
            TicketButtonStyle(fill: .mimiActionFill, ink: .mimiOnDark)
                .makeBody(configuration: configuration)
        } else {
            configuration.label
                .font(.custom(MimiFont.chunky, size: 17, relativeTo: .headline))
                .foregroundStyle(Color.mimiOnDark)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 50)
                .padding(.horizontal, Space.lg)
                .background(kind == .subtle ? Color.mimiOnDark.opacity(0.1) : .clear, in: TicketShape())
                .overlay {
                    if kind == .outline {
                        TicketShape().strokeBorder(Color.mimiOnDark.opacity(0.35), lineWidth: 1.5)
                    }
                }
                .contentShape(TicketShape())
                .pressable(configuration.isPressed)
        }
    }
}
