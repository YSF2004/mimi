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

    // Adaptive: pages, cards, text and lines follow the system appearance.
    static let mimiBg = Color(light: 0xFAF6EF, dark: 0x0F1814)
    static let mimiSurface = Color(light: 0xFFFFFF, dark: 0x18241E)
    static let mimiSurfaceAccent = Color(light: 0xE3F1E8, dark: 0x1C3527)
    static let mimiInk = Color(light: 0x14261E, dark: 0xF3EDE2)
    static let mimiInkMuted = Color(light: 0x5A675F, dark: 0xA3AFA7)
    /// Green for text and icons; brighter in dark mode so it stays readable.
    static let mimiAccent = Color(light: 0x1F7A4D, dark: 0x5CC48E)
    static let mimiSavings = Color(light: 0xB4510F, dark: 0xF2954F)
    static let mimiLine = Color(light: 0xE8E1D4, dark: 0x2A3A31)

    // Fixed: the same in both modes.
    /// Green behind cream text (buttons, chips, badges), deep enough for contrast in both modes.
    static let mimiAccentFill = Color(hex: 0x1F7A4D)
    /// Tonight, onboarding and the share image are always "night".
    static let mimiSurfaceInverse = Color(hex: 0x14261E)
    static let mimiOnDark = Color(hex: 0xFFF8EC)
    static let mimiHighlight = Color(hex: 0xF4B25F)
    /// Receipts are paper in both modes.
    static let mimiPaper = Color(hex: 0xFFFDF8)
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
        case .display: return ("Fraunces-SemiBold", 34, 38, -0.34, .largeTitle)
        case .title: return ("Fraunces-SemiBold", 26, 30, -0.13, .title)
        case .heading: return ("Fraunces-SemiBold", 20, 26, 0, .title3)
        // Numbers read like a receipt: monospaced everywhere.
        case .data: return ("IBMPlexMono-SemiBold", 22, 28, -0.44, .title2)
        case .body: return ("Inter-Regular", 15, 22, 0, .body)
        case .bodySmall: return ("Inter-Regular", 13, 18, 0, .footnote)
        case .label: return ("Inter-SemiBold", 14, 18, 0, .subheadline)
        case .eyebrow: return ("Inter-SemiBold", 12, 16, 0.96, .caption)
        case .nav: return ("Inter-Medium", 11, 14, 0, .caption2)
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
            .tracking(style.tracking)
            .lineSpacing(style.lineSpacing)
            .textCase(style.isUppercase ? .uppercase : nil)
    }

    func cardShadow() -> some View {
        shadow(color: Color.mimiSurfaceInverse.opacity(0.08), radius: 10, x: 0, y: 6)
    }
}

/// Button/Primary: pill-shaped, accent or ink fill, at least 48pt tall.
struct PrimaryButtonStyle: ButtonStyle {
    enum Tone { case accent, ink }
    var tone: Tone = .accent

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .mimiText(.label)
            .foregroundStyle(tone == .accent ? Color.mimiOnDark : Color.mimiBg)
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, Space.xxl)
            .background(tone == .accent ? Color.mimiAccentFill : Color.mimiInk, in: Capsule())
            .opacity(configuration.isPressed ? 0.85 : 1)
            .contentShape(Capsule())
    }
}
