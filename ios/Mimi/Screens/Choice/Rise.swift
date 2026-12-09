import SwiftUI
import MimiCore

extension View {
    /// Words rise into place, one after another, when their page arrives.
    func rise(_ active: Bool, order: Int) -> some View {
        modifier(Rise(active: active, order: order))
    }
}

struct Rise: ViewModifier {
    let active: Bool
    let order: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(active || reduceMotion ? 1 : 0)
            .offset(y: active || reduceMotion ? 0 : 18)
            .animation(reduceMotion ? nil : Motion.reveal.delay(active ? Double(order) * 0.06 : 0), value: active)
    }
}
