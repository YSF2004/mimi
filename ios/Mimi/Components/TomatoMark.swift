import SwiftUI

/// Mimi's tomato, drawn as vectors to match the app icon. Used where the app has a moment of
/// its own: setup, loading, empty and error states, and the end of a recipe.
struct TomatoMark: View {
    var size: CGFloat = 64

    var body: some View {
        ZStack {
            TomatoBody()
                .fill(Color(hex: 0xA92B16))
            TomatoBody()
                .fill(Color(hex: 0xD23D22))
                .scaleEffect(0.985)
                .offset(y: -size * 0.012)
            // Soft highlight, upper left.
            Capsule()
                .fill(Color.mimiOnDark.opacity(0.45))
                .frame(width: size * 0.16, height: size * 0.07)
                .rotationEffect(.degrees(-35))
                .offset(x: -size * 0.2, y: -size * 0.08)
                .blur(radius: size * 0.006)
            TomatoCalyx()
                .fill(Color(hex: 0x2B7340))
            TomatoStem()
                .stroke(Color(hex: 0x3F8E52), style: StrokeStyle(lineWidth: size * 0.045, lineCap: .round))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Wide, slightly flattened body with a soft dip where the calyx sits. Unit square, centered low.
private struct TomatoBody: Shape {
    func path(in rect: CGRect) -> Path {
        let r = rect.width * 0.33
        let center = CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.56)
        var path = Path()
        let steps = 180
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2 * .pi
            var x = r * 1.12 * cos(t)
            var y = r * 0.96 * sin(t)
            if y < 0 {
                y += r * 0.13 * exp(-pow(x / (r * 0.30), 2))
                y *= 0.96
            }
            x += center.x
            y += center.y
            if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        path.closeSubpath()
        return path
    }
}

/// Five pointed leaves fanning out from the top.
private struct TomatoCalyx: Shape {
    func path(in rect: CGRect) -> Path {
        let r = rect.width * 0.33
        let top = CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.56 - r * 0.80)
        var path = Path()
        let leaves: [(angle: Double, length: Double)] = [(200, 0.60), (340, 0.60), (150, 0.48), (30, 0.48), (95, 0.36)]
        for leaf in leaves {
            let a = leaf.angle * .pi / 180
            let length = r * leaf.length
            let width = r * 0.12
            let tip = CGPoint(x: top.x + length * cos(a), y: top.y + length * sin(a))
            let mid = CGPoint(x: top.x + length * 0.5 * cos(a), y: top.y + length * 0.5 * sin(a))
            let normal = CGPoint(x: -sin(a) * width * 1.6, y: cos(a) * width * 1.6)
            path.move(to: top)
            path.addQuadCurve(to: tip, control: CGPoint(x: mid.x + normal.x, y: mid.y + normal.y))
            path.addQuadCurve(to: top, control: CGPoint(x: mid.x - normal.x, y: mid.y - normal.y))
            path.closeSubpath()
        }
        path.addEllipse(in: CGRect(x: top.x - r * 0.12, y: top.y - r * 0.10, width: r * 0.24, height: r * 0.22))
        return path
    }
}

/// A short, slightly curved stem.
private struct TomatoStem: Shape {
    func path(in rect: CGRect) -> Path {
        let r = rect.width * 0.33
        let top = CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.56 - r * 0.80)
        var path = Path()
        path.move(to: top)
        path.addQuadCurve(
            to: CGPoint(x: top.x + r * 0.07, y: top.y - r * 0.32),
            control: CGPoint(x: top.x - r * 0.01, y: top.y - r * 0.2)
        )
        return path
    }
}

/// A tomato that gently breathes: the brand's loading indicator.
struct TomatoLoader: View {
    var size: CGFloat = 48
    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TomatoMark(size: size)
            .scaleEffect(pulse ? 1.06 : 0.94)
            .opacity(pulse ? 1 : 0.75)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { pulse = true }
            }
    }
}
