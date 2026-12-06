import SwiftUI
import MimiCore

/// The "mimi" wordmark: soft, chunky Fraunces letters, tomato i-dots, and one leaf on the last i. Drawn as vector
/// shapes (see WordmarkShapes.swift) so it is sharp at any size. `size` is roughly the
/// letter height in points.
struct Logo: View {
    enum Tone { case light, dark }
    var size: CGFloat = 32
    /// `.dark` is for dark backgrounds: the letters turn cream; the dots stay tomato.
    var tone: Tone = .light

    var body: some View {
        ZStack {
            WordmarkLetters()
                .fill(tone == .dark ? Color.mimiOnDark : Color.mimiInk)
            WordmarkDots()
                .fill(Color.mimiActionFill)
            WordmarkDotLeaves()
                .fill(Color(hex: 0x3F8E52))
        }
        .aspectRatio(Wordmark.aspectRatio, contentMode: .fit)
        .frame(height: size)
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
                    .font(.custom("BricolageGrotesque-SemiBold", size: max(10, min(width * 0.045, 13))))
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
