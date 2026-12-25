import UIKit

// App target only: the widget shares Theme.swift but can't reach UIApplication.
extension MimiAppearance {
    /// The tab bar in the page's colors: espresso under the pick's dark, full-screen food, so the page
    /// runs to the bottom edge; the usual cream everywhere else. The selected tab is cream or ink,
    /// never tomato: tomato is kept for the page's main action.
    /// From iOS 26 the bar is Liquid Glass: it already floats over the page and follows light or dark
    /// mode, ignoring the background color, so it keeps the usual colors there. The cream selected tab
    /// would hardly show on light glass.
    @MainActor
    static func setTabBar(dark: Bool) {
        var dark = dark
        if #available(iOS 26, *) { dark = false }
        let tabs = dark
            ? tabBar(background: UIColor(hex: 0x1F1511), line: UIColor(hex: 0x382A23),
                     muted: UIColor(hex: 0xC2AC9E), selected: UIColor(hex: 0xFFF4E6))
            : tabBar(background: dynamic(0xFFFDF8, 0x201713), line: dynamic(0xEFDFCC, 0x382A23),
                     muted: dynamic(0x7B655A, 0xC2AC9E), selected: dynamic(0x2B1B14, 0xF8EBDD))
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            for window in scene.windows {
                for bar in tabBars(in: window) {
                    bar.standardAppearance = tabs
                    bar.scrollEdgeAppearance = tabs
                }
            }
        }
    }

    private static func tabBars(in view: UIView) -> [UITabBar] {
        if let bar = view as? UITabBar { return [bar] }
        return view.subviews.flatMap(tabBars(in:))
    }
}
