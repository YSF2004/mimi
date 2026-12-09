import SwiftUI
import MimiCore

/// Mimi's drawing for a craving (a taco for Tex-Mex, a pot of chili...), or nothing if there isn't one.
struct CravingArt: View {
    let craving: Craving
    var size: CGFloat = 64

    static func has(_ craving: Craving) -> Bool { UIImage(named: "craving-\(craving.rawValue)") != nil }

    var body: some View {
        if Self.has(craving) {
            Image("craving-\(craving.rawValue)")
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}
