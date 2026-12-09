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

/// Font names. `chunky` is Fraunces 144pt SuperSoft Wonky Black, the face the wordmark is cut
/// from: soft, round and hungry. Used for big headlines only; Fraunces SemiBold carries smaller titles.
enum MimiFont {
    static let chunky = "Fraunces144ptSuperSoftWonky-Black"
    static let serif = "Fraunces-SemiBold"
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

/// The nine text styles from the brand board. Each scales with Dynamic Type.
enum MimiTextStyle {
    case display, title, heading, data, body, bodySmall, label, eyebrow, nav, receipt, receiptCaps

    private var spec: (font: String, size: CGFloat, lineHeight: CGFloat, tracking: CGFloat, relativeTo: Font.TextStyle) {
        switch self {
        case .display: return (MimiFont.chunky, 34, 38, -0.5, .largeTitle)
        case .title: return (MimiFont.chunky, 26, 30, -0.3, .title)
        case .heading: return ("Fraunces-SemiBold", 20, 26, 0, .title3)
        // Numbers in the text face with even-width digits; the typewriter face is for receipts only.
        case .data: return ("BricolageGrotesque-SemiBold", 26, 32, -0.3, .title2)
        case .body: return ("BricolageGrotesque-Regular", 17, 24, 0, .body)
        case .bodySmall: return ("BricolageGrotesque-Regular", 15, 20, 0, .subheadline)
        case .label: return ("BricolageGrotesque-SemiBold", 16, 21, 0, .callout)
        case .eyebrow: return ("BricolageGrotesque-SemiBold", 13, 17, 0.9, .footnote)
        case .nav: return ("BricolageGrotesque-Medium", 11, 14, 0, .caption2)
        case .receipt: return ("IBMPlexMono-Medium", 13, 18, 0, .footnote)
        case .receiptCaps: return ("IBMPlexMono-SemiBold", 12, 16, 0.72, .caption)
        }
    }

    var font: Font { Font.custom(spec.font, size: spec.size, relativeTo: spec.relativeTo) }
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
                .font(.custom(MimiFont.chunky, size: 18, relativeTo: .headline))
                .tracking(-0.2)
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

/// Mimi's four movements. Every animation in the app is one of these, so the whole app moves like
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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(isPressed && !reduceMotion ? 0.96 : 1)
            .brightness(isPressed ? -0.04 : 0)
            // Down instantly, back with a soft settle.
            .animation(isPressed ? nil : Motion.release, value: isPressed)
    }
}

extension View {
    func pressable(_ isPressed: Bool) -> some View { modifier(Pressable(isPressed: isPressed)) }
}

/// For icon buttons, chips and cards that draw their own look but should still squish.
struct MimiPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.pressable(configuration.isPressed)
    }
}

/// System chrome in the brand: Fraunces titles on butter, Bricolage Grotesque tab labels with tomato for the
/// selected tab. Applied once at launch through UIKit appearance proxies.
enum MimiAppearance {
    static func dynamic(_ light: UInt32, _ dark: UInt32) -> UIColor {
        UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) }
    }

    private static func font(_ name: String, _ size: CGFloat, _ style: UIFont.TextStyle) -> UIFont {
        let base = UIFont(name: name, size: size) ?? .systemFont(ofSize: size, weight: .semibold)
        return UIFontMetrics(forTextStyle: style).scaledFont(for: base)
    }

    static func apply() {
        let ink = dynamic(0x2B1B14, 0xF8EBDD)
        let muted = dynamic(0x7B655A, 0xC2AC9E)
        let tomato = dynamic(0xC8381F, 0xFF7A5C)
        let page = dynamic(0xFFF6EA, 0x140E0B)
        let surface = dynamic(0xFFFDF8, 0x201713)
        let line = dynamic(0xEFDFCC, 0x382A23)

        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: font("Fraunces-SemiBold", 18, .headline), .foregroundColor: ink,
        ]
        let largeTitleAttributes: [NSAttributedString.Key: Any] = [
            .font: font("Fraunces-SemiBold", 34, .largeTitle), .foregroundColor: ink,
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

        let tabs = tabBar(background: surface, line: line, muted: muted, selected: tomato)
        UITabBar.appearance().standardAppearance = tabs
        UITabBar.appearance().scrollEdgeAppearance = tabs

        let segments = UISegmentedControl.appearance()
        segments.selectedSegmentTintColor = UIColor(hex: 0xC8381F)
        segments.backgroundColor = surface
        segments.setTitleTextAttributes([.font: font("BricolageGrotesque-SemiBold", 13, .footnote), .foregroundColor: UIColor(hex: 0xFFF4E6)], for: .selected)
        segments.setTitleTextAttributes([.font: font("BricolageGrotesque-Medium", 13, .footnote), .foregroundColor: ink], for: .normal)
    }

    static func tabBar(background: UIColor, line: UIColor, muted: UIColor, selected: UIColor) -> UITabBarAppearance {
        let item = UITabBarItemAppearance()
        item.normal.iconColor = muted
        item.normal.titleTextAttributes = [.font: font("BricolageGrotesque-Medium", 11, .caption2), .foregroundColor: muted]
        item.selected.iconColor = selected
        item.selected.titleTextAttributes = [.font: font("BricolageGrotesque-SemiBold", 11, .caption2), .foregroundColor: selected]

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
