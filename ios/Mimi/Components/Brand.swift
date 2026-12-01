import SwiftUI
import MimiCore

/// The leaf from the logo, drawn on a 32-unit grid like the brand SVG.
private struct LeafShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width / 32
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * s, y: rect.minY + y * s) }
        var path = Path()
        path.move(to: p(8.5, 23.5))
        path.addCurve(to: p(24, 8.5), control1: p(8.5, 14.5), control2: p(14, 8.5))
        path.addCurve(to: p(8.5, 23.5), control1: p(24, 18.5), control2: p(18.5, 24.5))
        path.closeSubpath()
        return path
    }
}

private struct VeinShape: Shape {
    func path(in rect: CGRect) -> Path {
        let s = rect.width / 32
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 9 * s, y: rect.minY + 23 * s))
        path.addLine(to: CGPoint(x: rect.minX + 18.5 * s, y: rect.minY + 13.5 * s))
        return path
    }
}

struct LogoMark: View {
    var size: CGFloat = 32

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 10 / 32, style: .continuous)
                .fill(Color.mimiActionFill)
            LeafShape().fill(Color.mimiOnDark)
            VeinShape().stroke(Color.mimiActionFill, style: StrokeStyle(lineWidth: 1.6 * size / 32, lineCap: .round))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The "mimi" lockup: leaf mark plus lowercase Fraunces wordmark.
struct Logo: View {
    enum Tone { case light, dark }

    var size: CGFloat = 32
    /// `.dark` is for dark backgrounds: the wordmark turns cream.
    var tone: Tone = .light

    var body: some View {
        HStack(spacing: Space.sm) {
            LogoMark(size: size)
            Text("mimi")
                .font(.custom("Fraunces-SemiBold", size: size))
                .tracking(-size * 0.03)
                .foregroundStyle(tone == .dark ? Color.mimiOnDark : Color.mimiInk)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("mimi")
        .accessibilityAddTraits(.isHeader)
    }
}

/// A meal's photo or, for meals without real photography, a designed menu card: the craving and the
/// meal's name set in Fraunces on its color (just the initial when the tile is too small for words).
/// Never a stand-in photo of a different dish. Fills whatever frame the caller gives it.
struct MealPhotoView: View {
    let meal: Meal
    var monogramSize: CGFloat = 40

    var body: some View {
        Color.clear
            .overlay {
                switch meal.photo {
                case .asset(let name):
                    Image(name)
                        .resizable()
                        .scaledToFill()
                case .gradient(let from, let to):
                    GeometryReader { geo in
                        ZStack(alignment: .bottomLeading) {
                            LinearGradient(
                                colors: [Color(hex: from), Color(hex: to)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            if geo.size.width >= 120 {
                                menuCard(width: geo.size.width)
                            } else {
                                Text(String(meal.name.prefix(1)))
                                    .font(.custom("Fraunces-SemiBold", size: monogramSize))
                                    .foregroundStyle(Color.mimiOnDark.opacity(0.9))
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                            }
                        }
                    }
                }
            }
            .clipped()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(meal.name)
            .accessibilityAddTraits(.isImage)
    }

    private func menuCard(width: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(Color.mimiOnDark.opacity(0.3), lineWidth: 1)
                .padding(8)
            VStack(alignment: .leading, spacing: 4) {
                Text(meal.craving.label.uppercased())
                    .font(.custom("IBMPlexMono-SemiBold", size: max(9, min(width * 0.045, 13))))
                    .tracking(1)
                    .foregroundStyle(Color.mimiOnDark.opacity(0.75))
                    .lineLimit(1)
                Text(meal.name)
                    .font(.custom("Fraunces-SemiBold", size: min(width * 0.11, 34)))
                    .foregroundStyle(Color.mimiOnDark)
                    .lineLimit(3)
                    .minimumScaleFactor(0.7)
            }
            .padding(max(16, width * 0.08))
        }
    }
}

/// The required price-source disclosure, e.g. "US avg (BLS, Oct 2026) + sample prices". Never shown as live.
struct SourceLabel: View {
    var text: String = samplePriceSource

    var body: some View {
        Text(text)
            .mimiText(.bodySmall)
            .foregroundStyle(Color.mimiInkMuted)
    }
}

/// Mimi never claims anything about allergens, diets or health outcomes.
struct AllergenNote: View {
    var body: some View {
        Label {
            Text("Check labels for allergens.")
        } icon: {
            Image(systemName: "exclamationmark.triangle")
        }
        .mimiText(.bodySmall)
        .foregroundStyle(Color.mimiInkMuted)
    }
}
