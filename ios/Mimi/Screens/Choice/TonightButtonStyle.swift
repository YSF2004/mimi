import SwiftUI
import MimiCore

/// Secondary buttons on the dark screens: a thin cream outline for the way back, or a soft fill.
/// The main button there is PrimaryButtonStyle, the same tomato ticket as everywhere.
struct TonightButtonStyle: ButtonStyle {
    enum Kind { case outline, subtle }
    let kind: Kind

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
                .font(MimiFont.sans(17, .semibold, relativeTo: .headline))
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
