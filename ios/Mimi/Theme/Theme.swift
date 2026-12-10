import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }

    /// A color that follows light and dark mode.
    init(light: UInt32, dark: UInt32) {
        self.init(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    // Palette: a warm kitchen, tomato and espresso on butter cream, with yolk for prices on photos.
    // No green: done, checked and "yours" all use tomato, so the app speaks one color.

    // Adaptive: pages, cards, text and lines follow the system appearance.
    static let mimiBg = Color(light: 0xFFF6EA, dark: 0x140E0B)            // butter cream / dark roast
    static let mimiSurface = Color(light: 0xFFFDF8, dark: 0x201713)
    static let mimiSurfaceAccent = Color(light: 0xFBE6DF, dark: 0x3A1E17) // tomato tint, behind "have it"
    static let mimiInk = Color(light: 0x2B1B14, dark: 0xF8EBDD)           // espresso ink
    static let mimiInkMuted = Color(light: 0x7B655A, dark: 0xC2AC9E)
    /// Tomato for states: checked, done, yours. The same tomato as actions.
    static let mimiAccent = Color(light: 0xC8381F, dark: 0xFF7A5C)
    static let mimiLine = Color(light: 0xEFDFCC, dark: 0x382A23)
    /// Tomato for actions: links and tappable text.
    static let mimiAction = Color(light: 0xC8381F, dark: 0xFF7A5C)

    // Fixed: the same in both modes.
    /// Tomato behind cream text: primary buttons, selected chips, the logo.
    static let mimiActionFill = Color(hex: 0xC8381F)
    /// Tomato behind cream text, for states (swipe "Got it", pantry staples).
    static let mimiAccentFill = Color(hex: 0xC8381F)
    /// Tonight, onboarding, cook mode and the share image: warm espresso, so food photos glow.
    static let mimiSurfaceInverse = Color(hex: 0x1F1511)
    static let mimiOnDark = Color(hex: 0xFFF4E6)
    /// Yolk yellow: the brightest, hungriest color, saved for the one thing to tap.
    static let mimiHighlight = Color(hex: 0xF7B538)
    /// Receipts are paper in both modes.
    static let mimiPaper = Color(hex: 0xFFFCF5)
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// Mimi's two typefaces.
///
/// - **Sans:** the system face (SF Pro on iPhone). Everything you read to use the app: labels,
///   body, numbers, buttons. Prices are set in it too, because a serif's old-style figures make
///   "$1.80" bounce.
/// - **Serif:** Lyon Text, when a licensed copy is bundled (add its files to `Resources/Fonts` and
///   `UIAppFonts`), otherwise Georgia, which ships with iOS. Dish names and headings only: the menu voice.
///
/// Both scale with Dynamic Type relative to the text style they're given.
enum MimiFont {
    enum SerifWeight { case regular, bold }

    /// Lyon Text's PostScript names, if the app bundles it; nil falls back to Georgia.
    private static let lyon: (regular: String, bold: String)? = {
        func first(_ names: [String]) -> String? { names.first { UIFont(name: $0, size: 12) != nil } }
        guard let regular = first(["LyonText-Regular"]),
              let bold = first(["LyonText-Bold", "LyonText-Semibold", "LyonText-SemiBold"])
        else { return nil }
        return (regular, bold)
    }()

    static func serifName(_ weight: SerifWeight) -> String {
        switch weight {
        case .regular: return lyon?.regular ?? "Georgia"
        case .bold: return lyon?.bold ?? "Georgia-Bold"
        }
    }

    /// The serif, scaled with `relativeTo`; nil keeps it at a fixed size (tiles sized to their frame).
    static func serif(_ size: CGFloat, _ weight: SerifWeight = .bold, relativeTo style: Font.TextStyle? = .body) -> Font {
        guard let style else { return .custom(serifName(weight), fixedSize: size) }
        return .custom(serifName(weight), size: size, relativeTo: style)
    }

    /// The system sans. At a text style's own size it is that style (fully dynamic); at any other
    /// size it is scaled by the same factor as the style.
    static func sans(_ size: CGFloat, _ weight: Font.Weight = .regular, relativeTo style: Font.TextStyle? = .body) -> Font {
        guard let style else { return .system(size: size, weight: weight) }
        if style.defaultSize == size { return .system(style, weight: weight) }
        return .system(size: UIFontMetrics(forTextStyle: style.uiKit).scaledValue(for: size), weight: weight)
    }

    /// UIKit fonts for appearance proxies (navigation and tab bars).
    static func uiSerif(_ size: CGFloat, _ style: UIFont.TextStyle) -> UIFont {
        let base = UIFont(name: serifName(.bold), size: size) ?? .systemFont(ofSize: size, weight: .bold)
        return UIFontMetrics(forTextStyle: style).scaledFont(for: base)
    }

    static func uiSans(_ size: CGFloat, _ weight: UIFont.Weight, _ style: UIFont.TextStyle) -> UIFont {
        UIFontMetrics(forTextStyle: style).scaledFont(for: .systemFont(ofSize: size, weight: weight))
    }
}

private extension Font.TextStyle {
    /// The size of each style at the default ("Large") text size.
    var defaultSize: CGFloat {
        switch self {
        case .largeTitle: return 34
        case .title: return 28
        case .title2: return 22
        case .title3: return 20
        case .headline, .body: return 17
        case .callout: return 16
        case .subheadline: return 15
        case .footnote: return 13
        case .caption: return 12
        case .caption2: return 11
        default: return 17
        }
    }

    var uiKit: UIFont.TextStyle {
        switch self {
        case .largeTitle: return .largeTitle
        case .title: return .title1
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .callout: return .callout
        case .subheadline: return .subheadline
        case .footnote: return .footnote
        case .caption: return .caption1
        case .caption2: return .caption2
        default: return .body
        }
    }
}

enum Radius {
    static let sm: CGFloat = 12
    static let button: CGFloat = 16
    static let card: CGFloat = 22
}

enum Space {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 24
    static let xxxl: CGFloat = 32
}

/// Mimi's text styles. Serif for the menu voice (big headlines, titles, headings), the system sans
/// for everything else. Each scales with Dynamic Type.
enum MimiTextStyle {
    case display, title, heading, data, body, bodySmall, label, eyebrow, nav, receipt, receiptCaps

    private var spec: (font: Font, size: CGFloat, lineHeight: CGFloat, tracking: CGFloat) {
        switch self {
        case .display: return (MimiFont.serif(34, relativeTo: .largeTitle), 34, 39, -0.4)
        case .title: return (MimiFont.serif(26, relativeTo: .title), 26, 31, -0.2)
        case .heading: return (MimiFont.serif(20, relativeTo: .title3), 20, 25, 0)
        // Money and counts: the sans, with even-width digits (set in mimiText).
        case .data: return (MimiFont.sans(26, .bold, relativeTo: .title2), 26, 31, -0.3)
        case .body: return (MimiFont.sans(17, relativeTo: .body), 17, 22, 0)
        case .bodySmall: return (MimiFont.sans(15, relativeTo: .subheadline), 15, 20, 0)
        case .label: return (MimiFont.sans(16, .semibold, relativeTo: .callout), 16, 21, 0)
        case .eyebrow: return (MimiFont.sans(13, .semibold, relativeTo: .footnote), 13, 17, 0.6)
        case .nav: return (MimiFont.sans(11, .medium, relativeTo: .caption2), 11, 14, 0)
        case .receipt: return (MimiFont.sans(13, .medium, relativeTo: .footnote), 13, 18, 0)
        case .receiptCaps: return (MimiFont.sans(12, .semibold, relativeTo: .caption), 12, 16, 0.6)
        }
    }

    var font: Font { spec.font }
    var tracking: CGFloat { spec.tracking }
    var lineSpacing: CGFloat { max(0, spec.lineHeight - spec.size * 1.2) }
    var isUppercase: Bool { self == .eyebrow || self == .receiptCaps }
}

extension View {
    func mimiText(_ style: MimiTextStyle) -> some View {
        font(style.font)
            .monospacedDigit()
            .tracking(style.tracking)
            .lineSpacing(style.lineSpacing)
            .textCase(style.isUppercase ? .uppercase : nil)
    }

    func cardShadow() -> some View {
        shadow(color: Color.mimiSurfaceInverse.opacity(0.08), radius: 10, x: 0, y: 6)
    }
}

/// Mimi's buttons are tickets, not pills: a punched stub at the end, torn off along a perforation,
/// because every main action here is a little deal you're taking. The label is set in the wordmark's
/// face and sits left, like the name on a ticket; the stub holds the icon.
struct TicketShape: InsettableShape {
    /// Width of the stub after the perforation; 0 for a plain ticket with no notches.
    var stub: CGFloat = 0
    var radius: CGFloat = 18
    var notch: CGFloat = 6
    var inset: CGFloat = 0

    func inset(by amount: CGFloat) -> TicketShape {
        var shape = self
        shape.inset += amount
        return shape
    }

    func path(in fullRect: CGRect) -> Path {
        let rect = fullRect.insetBy(dx: inset, dy: inset)
        let body = Path(roundedRect: rect, cornerRadius: max(0, radius - inset), style: .continuous)
        guard stub > 0, rect.width > stub + radius else { return body }
        let x = rect.maxX - stub
        var holes = Path()
        holes.addEllipse(in: CGRect(x: x - notch, y: rect.minY - notch, width: notch * 2, height: notch * 2))
        holes.addEllipse(in: CGRect(x: x - notch, y: rect.maxY - notch, width: notch * 2, height: notch * 2))
        return body.subtracting(holes)
    }
}

/// Mimi's one main button: a rounded tomato key with a darker lip under it. Words only, centered.
struct TicketButtonStyle: ButtonStyle {
    var fill: Color
    var ink: Color
    var minHeight: CGFloat = 54

    func makeBody(configuration: Configuration) -> some View {
        MainButtonBody(label: configuration.label, isPressed: configuration.isPressed,
                       fill: fill, ink: ink, minHeight: minHeight)
    }

    private struct MainButtonBody<L: View>: View {
        let label: L
        let isPressed: Bool
        let fill: Color
        let ink: Color
        let minHeight: CGFloat
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.dynamicTypeSize) private var typeSize

        var body: some View {
            label
                .labelStyle(.titleOnly)
                .font(MimiFont.sans(17, .semibold, relativeTo: .headline))
                .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
                .padding(.horizontal, Space.lg)
                .padding(.vertical, Space.sm)
                .foregroundStyle(ink)
                .frame(maxWidth: .infinity, minHeight: minHeight)
                .modifier(Tactile(shape: TicketShape(), fill: fill, isPressed: isPressed))
                .opacity(isEnabled ? 1 : 0.45)
        }
    }
}

/// The main button on light pages: tomato, or espresso for a second action on the same page.
struct PrimaryButtonStyle: ButtonStyle {
    enum Tone { case accent, ink }
    var tone: Tone = .accent

    func makeBody(configuration: Configuration) -> some View {
        TicketButtonStyle(
            fill: tone == .accent ? Color.mimiActionFill : Color.mimiInk,
            ink: tone == .accent ? Color.mimiOnDark : Color.mimiBg
        ).makeBody(configuration: configuration)
    }
}

/// Mimi's five movements. Every animation in the app is one of these, so the whole app moves like
/// one thing. Springs are set by feel (how long, how much bounce), not by physics constants, and
/// all of them can be interrupted midway: a new change starts from wherever the last one is.
/// With Reduce Motion on, each becomes a short ease with no bounce; big movements (words rising,
/// the burst) are swapped for fades where they're drawn.
enum Motion {
    private static var reduced: Bool { UIAccessibility.isReduceMotionEnabled }
    private static let calm = Animation.easeOut(duration: 0.2)

    /// Letting go of a button. Touching down has no animation at all: the key goes down the
    /// instant a finger lands (like Calculator), then settles back more slowly than it went.
    static var release: Animation { reduced ? calm : .spring(duration: 0.38, bounce: 0.18) }
    /// Something changes place or state: rows, totals, chips, sections.
    static var settle: Animation { reduced ? calm : .spring(duration: 0.32, bounce: 0.08) }
    /// Something arrives: words rising onto a page, a total counting up, a tick drawing in.
    static var reveal: Animation { reduced ? calm : .spring(duration: 0.55, bounce: 0.12) }
    /// A moment worth marking: the list-done stamp, the burst, a staple added to the pantry.
    static var celebrate: Animation { reduced ? calm : .spring(duration: 0.6, bounce: 0.38) }
    /// Something steps out of the way, fast, so what takes its place is seen alone: the pick's
    /// words as its photo zooms into the dish page.
    static var leave: Animation { .easeOut(duration: 0.14) }
}

/// Mimi's main buttons have a darker lip under them, like a real key. Pressing pushes the face
/// down onto the lip, with a soft tap you can feel; letting go springs it back.
struct Tactile<S: Shape>: ViewModifier {
    let shape: S
    let fill: Color
    let isPressed: Bool
    var depth: CGFloat = 4
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .background {
                shape
                    .fill(fill)
                    .overlay {
                        // A little light across the top, so the face reads as rounded.
                        shape.fill(
                            LinearGradient(colors: [.white.opacity(0.2), .white.opacity(0)], startPoint: .top, endPoint: .center)
                        )
                    }
            }
            .offset(y: isPressed ? depth - 1 : 0)
            .background {
                shape
                    .fill(fill)
                    .brightness(-0.22)
                    .offset(y: depth)
            }
            .padding(.bottom, depth)
            .contentShape(shape)
            // Down instantly, back with a soft settle.
            .animation(isPressed || reduceMotion ? nil : Motion.release, value: isPressed)
            .sensoryFeedback(.impact(weight: .light, intensity: 0.7), trigger: isPressed) { _, pressed in pressed }
    }
}

/// The "squish": pressed controls shrink a little and spring back, like a real button.
struct Pressable: ViewModifier {
    let isPressed: Bool
    /// False for edge-to-edge things (a full-screen photo), which only darken a touch.
    var squish = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed && squish && !reduceMotion ? 0.96 : 1)
            .brightness(isPressed ? -0.04 : 0)
            // Down instantly, back with a soft settle.
            .animation(isPressed ? nil : Motion.release, value: isPressed)
    }
}

extension View {
    func pressable(_ isPressed: Bool, squish: Bool = true) -> some View { modifier(Pressable(isPressed: isPressed, squish: squish)) }
}

/// For icon buttons, chips and cards that draw their own look but should still squish.
struct MimiPressStyle: ButtonStyle {
    /// False for edge-to-edge things (a full-screen photo), which only darken a touch.
    var squish = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.pressable(configuration.isPressed, squish: squish)
    }
}

/// System chrome in the brand: serif titles on butter, system tab labels with ink for the
/// selected tab. Applied once at launch through UIKit appearance proxies.
enum MimiAppearance {
    static func dynamic(_ light: UInt32, _ dark: UInt32) -> UIColor {
        UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) }
    }

    static func apply() {
        let ink = dynamic(0x2B1B14, 0xF8EBDD)
        let muted = dynamic(0x7B655A, 0xC2AC9E)
        let page = dynamic(0xFFF6EA, 0x140E0B)
        let surface = dynamic(0xFFFDF8, 0x201713)
        let line = dynamic(0xEFDFCC, 0x382A23)

        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: MimiFont.uiSerif(18, .headline), .foregroundColor: ink,
        ]
        let largeTitleAttributes: [NSAttributedString.Key: Any] = [
            .font: MimiFont.uiSerif(34, .largeTitle), .foregroundColor: ink,
        ]

        let scrolled = UINavigationBarAppearance()
        scrolled.configureWithOpaqueBackground()
        scrolled.backgroundColor = page
        scrolled.shadowColor = line
        scrolled.titleTextAttributes = titleAttributes
        scrolled.largeTitleTextAttributes = largeTitleAttributes

        let atTop = UINavigationBarAppearance()
        atTop.configureWithTransparentBackground()
        atTop.titleTextAttributes = titleAttributes
        atTop.largeTitleTextAttributes = largeTitleAttributes

        UINavigationBar.appearance().standardAppearance = scrolled
        UINavigationBar.appearance().compactAppearance = scrolled
        UINavigationBar.appearance().scrollEdgeAppearance = atTop

        // Tomato is kept for the one main action on each screen; the selected tab is ink.
        let tabs = tabBar(background: surface, line: line, muted: muted, selected: ink)
        UITabBar.appearance().standardAppearance = tabs
        UITabBar.appearance().scrollEdgeAppearance = tabs

        let segments = UISegmentedControl.appearance()
        segments.selectedSegmentTintColor = ink
        segments.backgroundColor = surface
        segments.setTitleTextAttributes([.font: MimiFont.uiSans(13, .semibold, .footnote), .foregroundColor: page], for: .selected)
        segments.setTitleTextAttributes([.font: MimiFont.uiSans(13, .medium, .footnote), .foregroundColor: ink], for: .normal)
    }

    static func tabBar(background: UIColor, line: UIColor, muted: UIColor, selected: UIColor) -> UITabBarAppearance {
        let item = UITabBarItemAppearance()
        item.normal.iconColor = muted
        item.normal.titleTextAttributes = [.font: MimiFont.uiSans(10, .medium, .caption2), .foregroundColor: muted]
        item.selected.iconColor = selected
        item.selected.titleTextAttributes = [.font: MimiFont.uiSans(10, .semibold, .caption2), .foregroundColor: selected]

        let tabs = UITabBarAppearance()
        tabs.configureWithOpaqueBackground()
        tabs.backgroundColor = background
        tabs.shadowColor = line
        tabs.stackedLayoutAppearance = item
        tabs.inlineLayoutAppearance = item
        tabs.compactInlineLayoutAppearance = item
        return tabs
    }
}
