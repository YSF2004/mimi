import SwiftUI
import MimiCore

/// Back and save on the meal photo: a solid cream circle, legible over any dish. Always the light
/// drawing, in dark mode too: the photo is the same either way, and a dark circle disappears on it.
struct HeroCircleIcon: View {
    var systemImage: String?
    var icon: MimiIcon?
    var tint: Color = .mimiInk

    var body: some View {
        Group {
            if let icon {
                MiIcon(icon, size: 19)
            } else if let systemImage {
                Image(systemName: systemImage).symbolSize(15, weight: .bold)
            }
        }
            .foregroundStyle(tint)
            .frame(width: 36, height: 36)
            .background(Color.mimiSurface.opacity(0.94), in: Circle())
            .cardShadow()
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
            .environment(\.colorScheme, .light)
    }
}
