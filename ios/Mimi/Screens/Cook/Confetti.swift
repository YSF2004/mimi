import SwiftUI
import MimiCore

/// Little tomatoes, herbs and yolks falling once when dinner's ready.
struct Confetti: View {
    @State private var fall = false
    private let pieces: [(x: CGFloat, delay: Double, color: Color, size: CGFloat, spin: Double)] = (0..<26).map { i in
        let colors: [Color] = [.mimiActionFill, .mimiHighlight, .mimiAccentFill, .mimiOnDark]
        return (CGFloat((i * 37) % 100) / 100, Double(i % 7) * 0.06, colors[i % colors.count], CGFloat(6 + (i * 5) % 8), Double((i * 47) % 360))
    }

    var body: some View {
        GeometryReader { geo in
            ForEach(pieces.indices, id: \.self) { i in
                let piece = pieces[i]
                RoundedRectangle(cornerRadius: piece.size / 3)
                    .fill(piece.color)
                    .frame(width: piece.size, height: piece.size * 1.4)
                    .rotationEffect(.degrees(fall ? piece.spin + 240 : piece.spin))
                    .position(x: geo.size.width * piece.x, y: fall ? geo.size.height + 40 : -30)
                    .opacity(fall ? 0 : 1)
                    .animation(.easeIn(duration: 1.6).delay(piece.delay), value: fall)
            }
        }
        .frame(width: 320, height: 260)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { fall = true }
    }
}
