import SwiftUI
import MimiCore

/// Receipt paper: a rectangle whose bottom edge is torn into a zigzag.
struct TornPaperShape: Shape {
    var tooth: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let bottom = rect.maxY - tooth
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: bottom))
        var x = rect.maxX
        while x > rect.minX {
            path.addLine(to: CGPoint(x: x - tooth, y: rect.maxY))
            x -= tooth * 2
            path.addLine(to: CGPoint(x: max(rect.minX, x), y: bottom))
        }
        path.closeSubpath()
        return path
    }
}

struct ReceiptRule: View {
    var double = false

    var body: some View {
        if double {
            VStack(spacing: 3) {
                Rectangle().frame(height: 1.5)
                Rectangle().frame(height: 1.5)
            }
            .foregroundStyle(Color.mimiInk)
            .padding(.vertical, Space.md)
        } else {
            Line()
                .stroke(Color.mimiInk.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                .frame(height: 1)
                .padding(.vertical, Space.md)
        }
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            return path
        }
    }
}

/// The printed receipt for one swap. Used on the Tonight screen and inside the shared image.
struct ReceiptCard: View {
    let receipt: Receipt
    var footnote: String?
    /// Feed the receipt out from the top when it appears, like a till printing it.
    var prints = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var printed: CGFloat

    init(receipt: Receipt, footnote: String? = nil, prints: Bool = false) {
        self.receipt = receipt
        self.footnote = footnote
        self.prints = prints
        _printed = State(initialValue: prints ? 0 : 1)
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("Mimi · Tonight’s swap")
                .mimiText(.receiptCaps)
                .foregroundStyle(Color.mimiInk)
            Text("Per serving · \(receipt.dateLabel)")
                .mimiText(.receipt)
                .foregroundStyle(Color.mimiInkMuted)
                .padding(.top, 2)

            ReceiptRule()
            ForEach(receipt.items, id: \.label) { item in
                HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
                    Text(item.label)
                        .mimiText(.receiptCaps)
                        .foregroundStyle(Color.mimiInkMuted)
                        .frame(width: 70, alignment: .leading)
                    Text(item.name)
                        .mimiText(.receipt)
                        .strikethrough(item.struck)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(item.price)
                        .mimiText(.receipt)
                        .strikethrough(item.struck)
                }
                .foregroundStyle(item.struck ? Color.mimiInkMuted : Color.mimiInk)
                .padding(.vertical, 3)
                .accessibilityElement(children: .combine)
            }
            ReceiptRule()

            VStack(spacing: Space.sm) {
                ForEach(receipt.rows, id: \.label) { row in
                    HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
                        Text(row.label)
                            .mimiText(.receiptCaps)
                            .foregroundStyle(Color.mimiInkMuted)
                            .frame(width: 70, alignment: .leading)
                        Text(row.change)
                            .mimiText(.receipt)
                            .foregroundStyle(Color.mimiInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(row.delta)
                            .mimiText(.receiptCaps)
                            .foregroundStyle(color(for: row.tone))
                    }
                    .accessibilityElement(children: .combine)
                }
            }

            ReceiptRule(double: true)
            HStack(alignment: .firstTextBaseline) {
                Text("You save")
                    .mimiText(.receiptCaps)
                    .foregroundStyle(Color.mimiInk)
                Spacer()
                Text(receipt.savings)
                    .font(.custom("IBMPlexMono-SemiBold", size: 34, relativeTo: .largeTitle))
                    .tracking(-0.7)
                    .foregroundStyle(Color.mimiSavings)
            }
            .accessibilityElement(children: .combine)
            ReceiptRule()

            ForEach(receipt.finePrint, id: \.self) { line in
                Text(line)
                    .mimiText(.receipt)
                    .foregroundStyle(Color.mimiInkMuted)
            }
            if let footnote {
                Text(footnote)
                    .mimiText(.receipt)
                    .foregroundStyle(Color.mimiInkMuted)
                    .padding(.top, Space.sm)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Space.xl)
        .padding(.top, Space.xl)
        .padding(.bottom, Space.xxxl)
        .background(Color.mimiPaper, in: TornPaperShape())
        // Faint print lines, like thermal till paper.
        .overlay {
            ThermalGrain()
                .clipShape(TornPaperShape())
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        // Paper is paper in dark mode too, so its ink resolves as light-mode ink.
        .environment(\.colorScheme, .light)
        .mask(alignment: .top) {
            Rectangle().scaleEffect(x: 1, y: printed, anchor: .top)
        }
        .onAppear {
            guard printed < 1 else { return }
            if reduceMotion {
                printed = 1
            } else {
                withAnimation(.easeOut(duration: 0.55).delay(0.12)) { printed = 1 }
            }
        }
    }

    private func color(for tone: ScoreRow.Tone) -> Color {
        switch tone {
        case .accent: return .mimiAccent
        case .ink: return .mimiInk
        case .savings: return .mimiSavings
        }
    }
}

/// The two meal photos with an arrow: the craving faded, the swap ringed in apricot.
struct SwapPhotos: View {
    let original: Meal
    let swap: Meal

    var body: some View {
        HStack(spacing: Space.lg) {
            MealPhotoView(meal: original, monogramSize: 30)
                .frame(width: 80, height: 80)
                .clipShape(Circle())
                .saturation(0.6)
                .opacity(0.6)
            Image(systemName: "arrow.right")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Color.mimiHighlight)
            MealPhotoView(meal: swap, monogramSize: 36)
                .frame(width: 96, height: 96)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(Color.mimiHighlight, lineWidth: 4))
        }
        .accessibilityHidden(true)
    }
}

/// The shareable image: a 4:5 poster rendered with ImageRenderer at `renderScale` (1080 × 1350 px).
struct ReceiptPoster: View {
    let pair: SwapPair
    let receipt: Receipt

    static let size = CGSize(width: 480, height: 600)
    static let renderScale: CGFloat = 1080 / 480

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Logo(size: 22, tone: .dark)
                Spacer()
                Text(receipt.dateLabel)
                    .mimiText(.receiptCaps)
                    .foregroundStyle(Color.mimiOnDark.opacity(0.7))
            }
            Text("Tonight’s swap.")
                .font(.custom(MimiFont.chunky, size: 28))
                .foregroundStyle(Color.mimiOnDark)
                .padding(.top, Space.md)
            SwapPhotos(original: pair.original, swap: pair.swap)
                .scaleEffect(0.7)
                .frame(maxWidth: .infinity)
                .frame(height: 70)
            ReceiptCard(receipt: receipt)
            Spacer(minLength: Space.sm)
            Text("Made with mimi")
                .mimiText(.receipt)
                .foregroundStyle(Color.mimiOnDark.opacity(0.75))
                .frame(maxWidth: .infinity)
        }
        .padding(Space.xxl)
        .frame(width: Self.size.width, height: Self.size.height)
        .background(Color.mimiSurfaceInverse)
        // The shared image looks the same whatever mode the phone is in.
        .environment(\.colorScheme, .light)
    }
}

/// Tonight's hero: the swap as a big, warm photo (food sells food), with the original as a small,
/// faded "instead of" circle.
struct SwapHero: View {
    let original: Meal
    let swap: Meal
    var height: CGFloat = 260
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        MealPhotoView(meal: swap, monogramSize: 64)
            .frame(height: height)
            .frame(maxWidth: .infinity)
            .overlay {
                LinearGradient(
                    stops: [
                        .init(color: Color.mimiSurfaceInverse.opacity(0), location: 0.45),
                        .init(color: Color.mimiSurfaceInverse.opacity(0.88), location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .overlay(alignment: .bottomLeading) {
                HStack(alignment: .bottom, spacing: Space.md) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(swap.name)
                            .font(.custom(MimiFont.chunky, size: 26, relativeTo: .title2))
                            .foregroundStyle(Color.mimiOnDark)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                        Text("instead of \(original.name.lowercased())")
                            .font(.custom("BricolageGrotesque-Medium", size: 14, relativeTo: .subheadline))
                            .foregroundStyle(Color.mimiOnDark.opacity(0.8))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    Spacer(minLength: 0)
                    // At accessibility text sizes the name needs the room; the line above
                    // still names the original.
                    if !typeSize.isAccessibilitySize {
                        MealPhotoView(meal: original, monogramSize: 20)
                            .frame(width: 52, height: 52)
                            .clipShape(Circle())
                            .saturation(0.4)
                            .overlay(Circle().strokeBorder(Color.mimiOnDark.opacity(0.6), lineWidth: 2))
                    }
                }
                .padding(Space.lg)
                // The photo has a fixed height, so the text over it stops growing at AX1.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Mimi’s pick: \(swap.name), instead of \(original.name)")
            .accessibilityAddTraits(.isImage)
    }
}

/// Very faint horizontal lines every few points: the texture of thermal receipt paper.
struct ThermalGrain: View {
    var body: some View {
        Canvas { context, size in
            var y: CGFloat = 0
            while y < size.height {
                context.fill(
                    Path(CGRect(x: 0, y: y, width: size.width, height: 0.5)),
                    with: .color(Color(hex: 0x2B1B14).opacity(0.035))
                )
                y += 3
            }
        }
    }
}

/// Tonight's math on a strip of till paper, the one object no other food app has: what the
/// craving costs, what the swap costs, what you keep. It prints in when its page arrives.
struct ReceiptStrip: View {
    let pair: SwapPair
    var takeoutCents: Int?
    var isActive = true
    /// Servings the person cooks for. Above one, the saving is also shown for the whole pot.
    var servings = 1

    @State private var printed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let c = compareMeals(pair.original, pair.swap)
        let gain = proteinGainG(pair.original, pair.swap)
        let protein = gain > 0 ? "+\(Format.number(gain)) g protein" : "\(c.proteinRetainedPct)% protein kept"
        var footer = "\(protein) · \(pair.swap.timeMinutes) min · per serving"
        if let takeoutCents, takeoutCents > pair.swap.priceCentsPerServing {
            footer += " · \(Format.money(takeoutCents - pair.swap.priceCentsPerServing)) under your takeout"
        }

        return VStack(alignment: .leading, spacing: 4) {
            row(pair.original.name, Format.money(pair.original.priceCentsPerServing), muted: true)
            row(pair.swap.name, Format.money(pair.swap.priceCentsPerServing), muted: false)
            ReceiptRule().padding(.vertical, -6)
            HStack(alignment: .firstTextBaseline) {
                Text("You keep")
                    .mimiText(.receiptCaps)
                    .foregroundStyle(Color.mimiInk)
                Spacer(minLength: Space.sm)
                if servings > 1, c.priceSavingsCents > 0 {
                    Text("\(Format.money(c.priceSavingsCents * servings)) for \(servings) ·")
                        .font(.custom("IBMPlexMono-Medium", size: 12, relativeTo: .caption))
                        .foregroundStyle(Color.mimiInkMuted)
                }
                Text(Format.money(max(c.priceSavingsCents, 0)))
                    .font(.custom("IBMPlexMono-SemiBold", size: 20, relativeTo: .title3))
                    .foregroundStyle(Color.mimiSavings)
            }
            Text(footer)
                .font(.custom("IBMPlexMono-Medium", size: 11, relativeTo: .caption2))
                .foregroundStyle(Color.mimiInkMuted)
                .padding(.top, 2)
            Text("\(compactPriceSourceLabel([pair.original, pair.swap])). Check labels for allergens.")
                .font(.custom("IBMPlexMono-Medium", size: 11, relativeTo: .caption2))
                .foregroundStyle(Color.mimiInkMuted)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, Space.lg)
        .padding(.top, Space.md)
        .padding(.bottom, Space.md + 6)
        .background(Color.mimiPaper, in: TornPaperShape(tooth: 6))
        .overlay {
            ThermalGrain()
                .clipShape(TornPaperShape(tooth: 6))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .environment(\.colorScheme, .light)
        .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
        .mask(alignment: .top) {
            Rectangle().scaleEffect(x: 1, y: printed || reduceMotion ? 1 : 0.02, anchor: .top)
        }
        .onChange(of: isActive, initial: true) { _, active in
            guard active else { printed = false; return }
            guard !reduceMotion else { printed = true; return }
            withAnimation(.easeOut(duration: 0.5).delay(0.2)) { printed = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(pair.original.name) \(Format.money(pair.original.priceCentsPerServing)), \(pair.swap.name) \(Format.money(pair.swap.priceCentsPerServing)). You keep \(Format.money(max(c.priceSavingsCents, 0))) a serving\(servings > 1 ? ", \(Format.money(max(c.priceSavingsCents, 0) * servings)) for \(servings)" : ""). \(footer). Estimated prices. Check labels for allergens.")
    }

    private func row(_ name: String, _ price: String, muted: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.sm) {
            Text(name.uppercased())
                .mimiText(.receiptCaps)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(price)
                .mimiText(.receipt)
        }
        .foregroundStyle(muted ? Color.mimiInkMuted : Color.mimiInk)
    }
}

/// This week at a glance: one dot a day, filled on days you swapped. It starts empty every
/// week, so there is nothing to lose, only a week to fill.
struct WeekDots: View {
    let days: [Bool]
    var onDark = true

    var body: some View {
        let calendar = Calendar.current
        let symbols = calendar.veryShortWeekdaySymbols
        let first = calendar.firstWeekday - 1
        let todayIndex = (calendar.component(.weekday, from: .now) - 1 - first + 7) % 7
        let ink = onDark ? Color.mimiOnDark : Color.mimiInk
        HStack(spacing: Space.sm) {
            ForEach(0..<7, id: \.self) { i in
                VStack(spacing: 4) {
                    Circle()
                        .fill(days[safe: i] == true ? Color.mimiHighlight : ink.opacity(0.14))
                        .overlay {
                            if i == todayIndex {
                                Circle().strokeBorder(ink.opacity(0.8), lineWidth: 1.5)
                            }
                        }
                        .frame(width: 18, height: 18)
                        .animation(.snappy, value: days[safe: i])
                    Text(symbols[(i + first) % 7])
                        .font(.custom("IBMPlexMono-Medium", size: 11, relativeTo: .caption2))
                        .foregroundStyle(ink.opacity(i == todayIndex ? 1 : 0.6))
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(days.filter { $0 }.count) of 7 days with a swap this week")
    }
}

/// Savings counted in dinners: a bar that fills toward the next dinner your swaps pay for.
struct DinnerMeter: View {
    let progress: DinnerProgress
    var onDark = true

    var body: some View {
        let ink = onDark ? Color.mimiOnDark : Color.mimiInk
        VStack(alignment: .leading, spacing: 6) {
            Text(headline)
                .mimiText(.label)
                .foregroundStyle(ink)
            GeometryReader { geo in
                Capsule()
                    .fill(ink.opacity(0.14))
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(Color.mimiHighlight)
                            .frame(width: max(8, geo.size.width * progress.fraction))
                            .animation(.snappy(duration: 0.8), value: progress.fraction)
                    }
            }
            .frame(height: 8)
            Text("\(Format.money(progress.leftForNextCents)) to the next one · estimated")
                .font(.custom("IBMPlexMono-Medium", size: 11, relativeTo: .caption2))
                .foregroundStyle(ink.opacity(0.72))
        }
        .accessibilityElement(children: .combine)
    }

    private var headline: String {
        switch progress.dinners {
        case 0: "Your swaps are paying for a dinner"
        case 1: "Your swaps have paid for 1 dinner"
        default: "Your swaps have paid for \(progress.dinners) dinners"
        }
    }
}
